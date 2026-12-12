# Run after jekyll build: bundle exec ruby scripts/check_rendered_site.rb _site
require "json"
require "nokogiri"
require "uri"
require "yaml"

abort "Usage: #{$PROGRAM_NAME} BUILD_DIRECTORY" unless ARGV.size == 1
build = File.expand_path(ARGV.first)
Dir.chdir(File.expand_path("..", __dir__))
navigation = YAML.safe_load_file("_data/navigation.yml")
languages = navigation.fetch("languages").map { |item| item.fetch("lang") }
sections = navigation.fetch("main")
default = YAML.safe_load_file("_config.yml", aliases: true).fetch("locale")
base_url = nil
pages = {}
posts = {}

Dir.glob("**/*.html", base: build).each do |file|
  doc = Nokogiri::HTML5(File.read(File.join(build, file), encoding: "UTF-8"))
  section = doc.at_css("main > .site-article[data-section]")&.[]("data-section")
  is_post = doc.at_css("main[data-reader]")
  next unless is_post || section == "home" || sections.include?(section)
  headings = is_post ? is_post.css(".post-heading > h1") : doc.css("h1")
  abort "#{file}: expected one nonempty h1" unless headings.one? && !headings.first.text.strip.empty?
  key = [doc.at_css("html")["lang"], section]
  url = doc.at_css('head link[rel="canonical"][href]')&.[]("href")
  abort "#{file}: expected an absolute canonical URL" unless url && URI.parse(url).is_a?(URI::HTTP)
  if is_post
    abort "#{file}: duplicate canonical #{url}" if posts.key?(url)
    posts[url] = doc
    next
  end
  abort "#{file}: duplicate page for #{key.join('/')}" if pages.key?(key)
  if key == [default, "home"]
    # The built URL also reflects "jekyll build --baseurl", unlike the source configuration.
    base_url = url.delete_suffix(file.sub(/(^|\/)index\.html\z/, '\1'))
  end
  pages[key] = [url, doc]
end

expected = languages.product(sections | ["home"])
missing = expected - pages.keys
abort "Missing rendered pages: #{missing.map { |key| key.join('/') }.join(', ')}" unless missing.empty?
# Check deployed URLs, including builds under a project subdirectory.
sitemap = Nokogiri::XML(File.read(File.join(build, "sitemap.xml"))) { |xml| xml.strict }
indexed = sitemap.xpath("//*[local-name()='url']/*[local-name()='loc']").map(&:text)
abort "Duplicate sitemap URLs" unless indexed.uniq == indexed
published = pages.values.to_h.merge(posts)
unlisted = published.keys - indexed
abort "Canonical pages missing from sitemap: #{unlisted.join(', ')}" unless unlisted.empty?

# The plain-text directory lists canonical content in its actual language.
directory = File.read(File.join(build, "llms.txt"), encoding: "UTF-8")
directory_urls = directory.scan(/^- \[.+\]\((https?:\/\/\S+)\)$/).flatten
internal = directory_urls.select { |href| href.start_with?(base_url) }
directory_pages = pages.select { |(_, section), _| %w[home blog].include?(section) }.values.map(&:first)
expected_urls = (directory_pages + posts.keys).map { |href| href.gsub("(", "%28").gsub(")", "%29") }
abort "llms.txt must list each profile, archive and article once" unless internal.sort == expected_urls.sort

prefix = URI.parse(base_url).path
published.each do |url, doc|
  section = doc.at_css("main > .site-article[data-section]")&.[]("data-section")
  css = if posts.key?(url)
          "blog-reader"
        elsif section == "blog"
          "blog-archive"
        else
          "profile"
        end
  styles = doc.css('link[rel~="stylesheet"][href]').map { |el| URI.join(url, el["href"]).path }
  primary = styles.grep(%r{/assets/css/(?:main|blog|profile|blog-archive|blog-reader)\.css$})
  abort "#{url}: wrong stylesheet bundle" unless primary == [URI.join(base_url, "assets/css/#{css}.css").path]
  scripts = doc.css('script[src]').map { |el| URI.join(url, el["src"]).path }
  (styles + scripts).each do |path|
    next unless path.start_with?("#{prefix}assets/")
    abort "#{url}: missing #{path}" unless File.file?(File.join(build, path.delete_prefix(prefix)))
  end
  next unless posts.key?(url)
  metadata = JSON.parse(doc.at_css('script[type="application/ld+json"]').text)
  abort "#{url}: article metadata points elsewhere" unless metadata["@id"] == url && metadata["@type"] == "BlogPosting"
  abort "#{url}: article language differs from text" unless metadata["inLanguage"] == doc.at_css(".post-prose")["lang"]
  abort "#{url}: incorrect article author" unless metadata.dig("author", "name") == doc.at_css('meta[name="author"]')["content"]
end

blog_url, default_blog = pages.fetch([default, "blog"])
index_url = URI.join(blog_url, default_blog.at_css("[data-archive]")["data-index"])
abort "Shared search index must live beside the default archive" unless index_url.path == URI.join(blog_url, "search.json").path
entries = JSON.parse(File.read(File.join(build, index_url.path.delete_prefix(prefix))))

expected.each do |lang, section|
  url, doc = pages.fetch([lang, section])
  destination = lambda do |link|
    uri = URI.join(url, link["href"])
    abort "#{url}: navigation URL contains a query" if uri.query
    uri.to_s
  end
  brand = doc.at_css(".site-brand[href]")
  abort "#{url}: incorrect home link" unless brand && destination.call(brand) == pages.fetch([lang, "home"]).first
  primary = doc.css("nav.primary-nav a[href]")
  abort "#{url}: navigation links must have a complete URL" unless primary.all? { |a| URI.parse(a["href"]).absolute? }
  nav = primary.map(&destination)
  abort "#{url}: incorrect main navigation" unless nav == sections.map { |key| pages.fetch([lang, key]).first }
  picker = doc.at_css("details.language-picker")
  abort "#{url}: missing native language selector" unless picker&.at_css("summary")
  links = picker.css("a[hreflang][href]").map { |a| [a["hreflang"], destination.call(a)] }
  translated = languages.map { |other| [other, pages.fetch([other, section]).first] }
  abort "#{url}: language links must lead to each edition of this page" unless links.sort == translated.sort

  if section == "blog"
    index = URI.join(url, doc.at_css("[data-archive]")["data-index"])
    abort "#{url}: search cache URL differs across languages" unless index == index_url
    keys = doc.css("[data-post]").map do |row|
      link = row.at_css("a[rel~=bookmark][href]")
      abort "#{url}: expected a summary with a linked heading" unless row.name == "section" && link&.at_css("h3")
      entry = URI.parse(link["href"])
      entry.query = nil
      abort "#{url}: expected an absolute article URL, got #{entry}" unless posts.key?(entry.to_s)
      row["data-search-path"] || entry.path
    end
    abort "#{url}: search index and static list differ" unless keys.sort == entries.keys.sort
  end
  next unless section == "home"
  abort "#{url}: missing directory enhancement" unless doc.css("script[src]").any? { |el| URI.parse(el["src"]).path.end_with?("/assets/js/about-toc.js") }
  headings = doc.css(".about-body > section[id]").map { |el| ["##{el['id']}", el.at_css("h2").text.strip] }
  toc = doc.css(".about-toc a").map { |a| [a["href"], a.text.strip] }
  abort "#{url}: directory links and headings must match" unless toc == headings && !toc.empty?
  anchors = headings.map(&:first)
  shared_order = navigation.fetch("about_sections").map { |id| "##{id}" }
  abort "#{url}: incorrect section order" unless anchors == shared_order.select { |anchor| anchors.include?(anchor) }
  abort "#{url}: missing news or publications" unless %w[#news #publications].all? { |id| anchors.include?(id) }
  ids = doc.css("[id]").map { |el| el["id"] }
  abort "#{url}: duplicate fragment IDs" unless ids == ids.uniq
  begin
    schemas = doc.css('script[type="application/ld+json"]').map { |el| JSON.parse(el.content) }
  rescue JSON::ParserError => e
    abort "#{url}: invalid JSON-LD (#{e.message})"
  end
  profile = schemas.find { |schema| schema.is_a?(Hash) && schema["@type"] == "ProfilePage" }
  archive_url = pages.fetch([lang, "blog"]).first
  abort "#{url}: profile must link its language's blog" unless profile.fetch("relatedLink") == archive_url
  if lang == default
    website = schemas.find { |schema| schema["@type"] == "WebSite" }
    archives = languages.map { |edition| [edition, pages.fetch([edition, "blog"]).first] }
    linked = website.fetch("hasPart").map { |part| [part.fetch("inLanguage"), part.fetch("@id")] }
    abort "#{url}: website must identify each blog edition" unless linked.sort == archives.sort
  end
  titles = doc.css("#interests .interest-row h3").map { |heading| heading.text.strip }
  person = profile&.fetch("mainEntity", nil)
  intro = doc.at_css("#overview .article-intro")
  summary = doc.at_css('meta[name="description"]')["content"]
  if intro && (intro.text.split.join(" ") != summary || person.fetch("description") != summary)
    abort "#{url}: search summary must come from the visible introduction"
  end
  identity = doc.at_css('main[aria-labelledby="profile-name"] > section.profile-rail [itemtype="https://schema.org/Person"]')
  abort "#{url}: missing primary profile heading" unless identity&.at_css('h1#profile-name[itemprop="name"]')&.text == person["name"]
  accounts = identity.css("a[href]").map { |link| link["href"] }.grep(%r{\Ahttps?://}).uniq
  abort "#{url}: sameAs must match public profile accounts" unless person.fetch("sameAs") == accounts
  verified = identity.css("a[rel~=me]").map { |link| link["href"] }
  abort "#{url}: linked identities disagree with profile" unless verified == identity.css('a[itemprop="sameAs"]').map { |link| link["href"] }
  if lang == default
    abort "#{url}: text directory contains an unknown account" unless (directory_urls - internal - accounts).empty?
  end
  unless person.is_a?(Hash) && person["@type"] == "Person" && person["knowsAbout"] == titles
    abort "#{url}: ProfilePage.mainEntity.knowsAbout must match visible topic headings in order"
  end
end

puts "Verified #{expected.size} navigation pages, #{languages.size} languages, article count #{posts.size}."
