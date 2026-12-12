# Exercise translated, untranslated and unkeyed posts without publishing fixtures.
require "fileutils"
require "jekyll"
require "json"
require "nokogiri"
require "tmpdir"
require "uri"

def check(condition, message)
  abort "Blog check failed: #{message}" unless condition
end

Dir.mktmpdir("blog-build") do |dir|
  source = File.join(dir, "source")
  build = File.join(dir, "site")
  FileUtils.mkdir_p(source)
  root = File.expand_path("..", __dir__)
  %w[_config.yml _data _includes _layouts _pages _sass assets images].each do |path|
    FileUtils.cp_r(File.join(root, path), source)
  end
  posts = File.join(source, "_posts")
  Dir.mkdir(posts)
  fixtures = [
    ["2025-05-01-first", "zh-CN", "第一篇", nil, false],
    ["2025-06-05-second", "zh-CN", "第二篇", "pair", true],
    ["2026-06-05-translated", "en", "Translated essay", "pair", false],
    ["2024-02-01-solo", "en", "English only", nil, false]
  ]
  fixtures.each do |name, lang, title, key, pinned|
    File.write(File.join(posts, "#{name}.md"), <<~POST)
      ---
      title: #{title}
      description: A brief summary
      lang: #{lang}
      #{ "translation_key: #{key}" if key }
      #{ "permalink: /en/blog/translated/" if title == "Translated essay" }
      #{ "author: Guest" if title == "English only" }
      pinned: #{pinned}
      tags: [notes, #{lang}]
      last_modified_at: 2025-06-07
      ---
      ## Section

      Searchable full text for #{title} (#{lang}).

      ~~~ruby
      puts "notes"
      ~~~

      ![Portrait](/images/AmberCC.png)
    POST
  end

  Dir.chdir(source) do
    options = Jekyll.configuration("source" => source, "destination" => build)
    Jekyll::Site.new(options).process
  end
  read = ->(path) { Nokogiri::HTML5(File.read(File.join(build, path, "index.html"))) }
  zh = read.call("blog")
  legacy = read.call("year-archive")
  check(legacy.at_css('link[rel="canonical"]')["href"] == zh.at_css('link[rel="canonical"]')["href"], "legacy archive canonical")
  check(legacy.at_css('meta[http-equiv="refresh"]')["content"].end_with?("url=/blog/"), "legacy archive redirect")
  check(File.read(File.join(build, "year-archive/search.json")) == File.read(File.join(build, "blog/search.json")), "legacy search endpoint")
  en = read.call("en/blog")
  check(zh.css("[data-post] h3").map(&:text) == ["第二篇", "第一篇", "English only"], "Chinese catalog")
  check(en.css("[data-post] h3").map(&:text) == ["Translated essay", "第一篇", "English only"], "English catalog")
  check(zh.css("[data-categories] button").map(&:text).include?("杂谈"), "category missing")
  check(en.at_css("section[data-group] h2").text == "Pinned", "source pin")
  en_rows = en.css("[data-post]")
  check(en_rows.all? { |row| row.at_css("a[rel~=bookmark] > h3") }, "article link retains its heading in reading mode")
  check(en_rows.first["data-year"] == "2025" && en_rows.first.at_css("time").text == "2025.06.05", "source date")
  check(en_rows.all? { |row| row["data-category"] == "essays" }, "shared category")
  check(en_rows[1].at_css(".blog-meta").text.include?("Chinese") && en_rows[1].at_css("a[rel~=bookmark]")["hreflang"] == "zh-CN", "Chinese fallback label")
  check(zh.css("[data-post]").last.at_css(".blog-meta").text.include?("英文"), "English fallback label")
  paths = zh.css("[data-post] a[rel~=bookmark]").map { |link| URI.parse(link["href"]).path }
  en_links = en_rows.map { |row| row.at_css("a[rel~=bookmark]")["href"] }
  en_paths = en_links.map { |href| URI.parse(href).path }
  check(URI.parse(en_links[1]).request_uri == paths[1] + "?ui=en", "keep the English interface for Chinese text")
  check(URI.parse(zh.css("[data-post] a[rel~=bookmark]").last["href"]).request_uri == paths.last + "?ui=zh-CN", "keep the Chinese interface for English text")
  check(paths == ["/blog/2025/06/second/", "/blog/2025/05/first/", "/blog/2024/02/solo/"], "source permalinks")
  check(en_paths == ["/en/blog/translated/", *paths.drop(1)], "preferred and fallback links")
  directory = File.read(File.join(build, "llms.txt"))
  unique_editions = fixtures.all? { |_, _, title, *| directory.scan("[#{title} · ").one? }
  check(!directory.include?("?ui=") && unique_editions, "plain-text directory lists only actual editions once")
  shared_index = zh.at_css("[data-archive]")["data-index"]
  check(URI.parse(shared_index).path == "/blog/search.json" && en.at_css("[data-archive]")["data-index"] == shared_index, "one search cache entry across languages")
  check(en_rows.map { |row| row["data-search-path"] } == [paths.first, nil, nil], "only a different edition needs a search key")
  [zh, en].each do |doc|
    catalog = JSON.parse(doc.at_css('script[type="application/ld+json"]').text)
    listed = doc.css("[data-post] a[rel~=bookmark]").map { |a| [URI.parse(a["href"]).path, a["hreflang"], a.text] }
    indexed = catalog.fetch("hasPart").map { |item| [URI.parse(item.fetch("@id")).path, item["inLanguage"], item["headline"]] }
    check(catalog["@type"] == "CollectionPage" && indexed.sort == listed.sort, "search metadata mirrors the visible catalog")
    owner = catalog.fetch("author")
    check(owner["name"] == doc.at_css(".profile-rail [itemprop='name']").text.strip, "catalog names the profile owner")
    check(owner.fetch("sameAs") == doc.css(".profile-rail a[href^='http']").map { |a| a["href"] }, "catalog links public author accounts")
    status = doc.at_css("[data-no-results][hidden]")
    check(status && status.text.empty? && !status["data-no-results"].empty?, "no empty-search message in the initial archive text")
    catalog.fetch("hasPart").each do |item|
      url = URI.parse(item.fetch("url"))
      detail = read.call(url.path)
      article = JSON.parse(detail.at_css('script[type="application/ld+json"]').text)
      check(item["@id"] == article["url"] && url.absolute? && url.query.nil?, "catalog uses the article canonical")
      check(detail.at_css('meta[name="author"]')["content"] == article.dig("author", "name"), "HTML author matches structured data")
      check(detail.at_css('meta[property="article:section"]')["content"] == item["articleSection"], "consistent article categories")
      check(item["datePublished"] == detail.at_css(".post-heading time")["datetime"], "published date belongs to the selected edition")
      check(item["articleSection"] == detail.at_css(".post-category a").text, "article category uses the content language")
      check(item.fetch("description") == "A brief summary", "catalog carries the post summary")
      if item["headline"] == "English only"
        check(item["author"] == article["author"] && item["author"]["name"] == "Guest", "guest authors keep their own identity")
      else
        check(item["author"]["@id"] == owner.fetch("@id") && article["author"]["@id"] == owner["@id"], "shared author identity")
      end
    end
  end
  {"blog" => paths, "en/blog" => en_paths}.each do |archive, links|
    index = JSON.parse(File.read(File.join(build, archive, "search.json")))
    check(index.keys.sort == links.sort, "#{archive} search matches archive")
    check(["第二篇", "Translated essay"].all? { |title| index.fetch(links.first).include?("Searchable full text for #{title}") }, "search across translations")
  end
  post = read.call(paths.first)
  translation = read.call(en_paths.first)
  original_url = post.at_css('link[rel="canonical"]')["href"]
  check([post, translation].all? { |doc| doc.at_css("[data-post-views]")["data-post-views"] == original_url }, "shared counter URL")
  check(translation.at_css('link[rel="canonical"]')["href"] != original_url, "translation canonical URL")
  fallback = read.call(paths[1])
  original = JSON.parse(post.at_css('script[type="application/ld+json"]').text)
  translated = JSON.parse(translation.at_css('script[type="application/ld+json"]').text)
  check(original.fetch("workTranslation").map { |edition| edition["@id"] } == [translated["@id"]], "link real translations")
  check(translated.dig("translationOfWork", "@id") == original_url, "translation points back to the original")
  check(!JSON.parse(fallback.at_css('script[type="application/ld+json"]').text).key?("workTranslation"), "interface fallback is not a translation")
  picker = fallback.at_css(".language-picker a[hreflang='en']")
  fallback_url = fallback.at_css('link[rel="canonical"]')["href"]
  check(URI.join(fallback_url, picker["href"]).to_s == en_links[1], "language switch stays on the article")
  english = fallback.at_css('template[data-post-ui="en"]')
  check(english && english.at_css(".back-to-blog")["href"] == "/en/blog/" && english.at_css(".back-to-blog").text.include?("Blog"), "localized reader controls")
  check(english.at_css(".language-picker a[aria-current='true']")["hreflang"] == "en", "selected interface language")
  check(fallback.at_css(".post-prose")["lang"] == "zh-CN" && english.at_css(".post-prose").text.strip.empty?, "original article body rendered once")
  check(post.css("h1").map(&:text) == ["第二篇"], "article heading")
  check(post.at_css(".post-prose pre code") && post.at_css(".post-prose img"), "Markdown rendering")
  check(post.at_css("a[hreflang='en']")["href"].include?("/translated/"), "switch to translation")
  check(post.css(".post-neighbors a, .post-related a").map { |a| URI.parse(a["href"]).path }.uniq == paths.drop(1), "catalog navigation")
  check(post.at_css("script[src*='blog-views']") && post.at_css("[data-post-views][hidden]"), "counter hook")
  check(zh.css("script[src*='blog-views']").empty?, "archive must not record individual reads")
  def styles(doc)
    doc.css('link[rel="stylesheet"]').map { |el| File.basename(URI.parse(el["href"]).path) }
  end
  check(styles(post) == %w[blog-reader.css blog-code.css], "only reader and syntax styles for code")
  check(styles(zh) == ["blog-archive.css"] && styles(en) == styles(zh), "only archive styles on lists")
  check(post.css(".about-toc, #comments, .page__comments, .page__meta-readtime").empty?, "unexpected article furniture")
  schema = post.css('script[type="application/ld+json"]').map { |el| JSON.parse(el.text) }
  check(schema.any? { |s| s["@type"] == "BlogPosting" && s["dateModified"] }, "article search metadata")
  %w[zh-CN en].each do |lang|
    feed = Nokogiri::XML(File.read(File.join(build, "feed", "#{lang}.xml"))) { |config| config.strict }
    entries = feed.xpath("//atom:entry", "atom" => "http://www.w3.org/2005/Atom")
    archive_url = (lang == "en" ? en : zh).at_css('link[rel="canonical"]')["href"]
    check(feed.at_xpath("/*[local-name()='feed']/*[local-name()='link' and not(@rel)]")["href"] == archive_url, "feed links to localized archive")
    ns = {"a" => "http://www.w3.org/2005/Atom"}
    check(entries.last.at_xpath("a:author/a:name", ns).text == "Guest" && !entries.last.at_xpath("a:author/a:uri", ns), "no owner attribution for guests")
    entries.each do |entry|
      target = URI.parse(entry.at_xpath("a:link[@rel='alternate']", ns)["href"])
      page = read.call(target.path)
      check(entry.at_xpath("a:published", ns).text == page.at_css(".post-heading time")["datetime"], "feed publication date")
      check(entry.at_xpath("a:category", ns)["label"] == page.at_css(".post-category a").text, "feed section")
      check(entry.at_xpath("a:author/a:name", ns).text == page.at_css('meta[name="author"]')["content"], "feed credit")
    end
    check(entries.size == 3 && entries.first.at_xpath("./*[local-name()='id']").text == original_url, "stable feed identity")
    check(entries.map { |entry| entry.attribute_with_ns("lang", "http://www.w3.org/XML/1998/namespace")&.value } == [lang, "zh-CN", "en"], "feed languages")
  end
  puts "Bilingual articles, archive, navigation, search index, metadata and counter hooks verified."
end
