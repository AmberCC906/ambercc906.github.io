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

Dir.glob("**/*.html", base: build).each do |file|
  doc = Nokogiri::HTML5(File.read(File.join(build, file), encoding: "UTF-8"))
  section = doc.at_css("article[data-section]")&.[]("data-section")
  next unless section == "home" || sections.include?(section)
  headings = doc.css("h1")
  abort "#{file}: expected one nonempty h1" unless headings.one? && !headings.first.text.strip.empty?
  key = [doc.at_css("html")["lang"], section]
  abort "#{file}: duplicate page for #{key.join('/')}" if pages.key?(key)
  url = doc.at_css('head link[rel="canonical"][href]')&.[]("href")
  abort "#{file}: expected an absolute canonical URL" unless url && URI.parse(url).is_a?(URI::HTTP)
  if key == [default, "home"]
    # The built URL also reflects "jekyll build --baseurl", unlike the source configuration.
    base_url = url.delete_suffix(file.sub(/(^|\/)index\.html\z/, '\1'))
  end
  pages[key] = [url, doc]
end

expected = languages.product(sections | ["home"])
missing = expected - pages.keys
abort "Missing rendered pages: #{missing.map { |key| key.join('/') }.join(', ')}" unless missing.empty?
abort "Missing generated assets/css/profile.css" unless File.file?(File.join(build, "assets/css/profile.css"))

expected.each do |lang, section|
  url, doc = pages.fetch([lang, section])
  styles = doc.css('link[rel~="stylesheet"][href]').map { |el| URI.join(url, el["href"]) }
  profile_css = URI.join(base_url, "assets/css/profile.css").path
  profile_style = styles.find { |uri| uri.path == profile_css }
  unless profile_style && styles.none? { |uri| uri.path == URI.join(base_url, "assets/css/main.css").path }
    abort "#{url}: expected the lightweight profile stylesheet"
  end

  destination = lambda do |link|
    uri = URI.join(url, link["href"])
    abort "#{url}: navigation URL contains a query" if uri.query
    uri.to_s
  end
  brand = doc.at_css(".site-brand[href]")
  abort "#{url}: incorrect home link" unless brand && destination.call(brand) == pages.fetch([lang, "home"]).first
  nav = doc.css("nav.primary-nav a[href]").map(&destination)
  abort "#{url}: incorrect main navigation" unless nav == sections.map { |key| pages.fetch([lang, key]).first }
  picker = doc.at_css("details.language-picker")
  abort "#{url}: missing native language selector" unless picker&.at_css("summary")
  links = picker.css("a[hreflang][href]").map { |a| [a["hreflang"], destination.call(a)] }
  translated = languages.map { |other| [other, pages.fetch([other, section]).first] }
  abort "#{url}: language links must lead to each edition of this page" unless links.sort == translated.sort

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
  accounts = doc.css(".author__urls a[href]").map { |link| link["href"] }.grep(%r{\Ahttps?://}).uniq
  abort "#{url}: sameAs must match public profile accounts" unless person.fetch("sameAs") == accounts
  unless person.is_a?(Hash) && person["@type"] == "Person" && person["knowsAbout"] == titles
    abort "#{url}: ProfilePage.mainEntity.knowsAbout must match visible topic headings in order"
  end
end

puts "#{expected.size} rendered navigation pages across #{languages.size} languages verified."
