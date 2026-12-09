# Exercise the reading and archive templates even before the first article is published.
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
    ["2025-05-01-first", "zh-CN", "第一篇", "first", false],
    ["2025-06-05-second", "zh-CN", "第二篇", "pair", true],
    ["2025-06-05-translated", "en", "Translated essay", "pair", false]
  ]
  fixtures.each do |name, lang, title, key, pinned|
    File.write(File.join(posts, "#{name}.md"), <<~POST)
      ---
      title: #{title}
      description: A brief summary
      lang: #{lang}
      translation_key: #{key}
      pinned: #{pinned}
      tags: [notes]
      last_modified_at: 2025-06-07
      ---
      ## Section

      Searchable full text for #{key}.

      ~~~ruby
      puts "notes"
      ~~~

      ![Portrait](/images/AmberCC.png)
    POST
  end

  options = Jekyll.configuration("config" => File.join(source, "_config.yml"), "source" => source, "destination" => build)
  Jekyll::Site.new(options).process
  read = ->(path) { Nokogiri::HTML5(File.read(File.join(build, path, "index.html"))) }
  zh = read.call("year-archive")
  en = read.call("en/blog")
  check(zh.css("[data-post] h3").map(&:text) == %w[第二篇 第一篇], "pin, chronology or duplicate")
  check(en.css("[data-post] h3").map(&:text) == ["Translated essay"], "language membership")
  check(zh.css("[data-categories] button").map(&:text).include?("杂谈"), "category missing")
  index = JSON.parse(File.read(File.join(build, "year-archive/search.json")))
  check(index.size == 2 && index.values.all? { |item| item.include?("Searchable full text") }, "full-text index")
  paths = zh.css("[data-post] h3 a").map { |link| URI.parse(link["href"]).path }
  check(paths == ["/blog/2025/06/second/", "/blog/2025/05/first/"], "default permalink")
  post = read.call(paths.first)
  check(post.css("h1").map(&:text) == ["第二篇"], "article heading")
  check(post.at_css(".post-prose pre code") && post.at_css(".post-prose img"), "Markdown rendering")
  check(post.at_css("a[hreflang='en']")["href"].include?("/translated/"), "switch to translation")
  check(post.css(".post-neighbors a, .post-related a").map { |a| a["href"] }.uniq == [paths.last], "same-language navigation")
  check(post.at_css("script[src*='blog-views']") && post.at_css("[data-post-views][hidden]"), "counter hook")
  check(zh.css("script[src*='blog-views']").empty?, "archive must not record individual reads")
  check(post.at_css("link[href*='blog-code.css']") && post.at_css("link[href*='profile.css']"), "post-specific styles")
  check(post.css(".about-toc, #comments, .page__comments, .page__meta-readtime").empty?, "unexpected article furniture")
  schema = post.css('script[type="application/ld+json"]').map { |el| JSON.parse(el.text) }
  check(schema.any? { |s| s["@type"] == "BlogPosting" && s["dateModified"] }, "article search metadata")
  check(File.read(File.join(build, "feed/zh-CN.xml")).include?("第二篇"), "language feed")
  puts "Bilingual articles, archive, navigation, search index, metadata and counter hooks verified."
end
