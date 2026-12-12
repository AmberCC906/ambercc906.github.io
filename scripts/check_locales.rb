# Checks the translations and routes used by the public site. Requires only Ruby.
require "date"
require "yaml"

Dir.chdir(File.expand_path("..", __dir__))

def string_fields(node, path = "")
  return {path => node} unless node.is_a?(Hash)

  node.each_with_object({}) do |(name, child), fields|
    child_path = path.empty? ? name : "#{path}.#{name}"
    fields.merge!(string_fields(child, child_path))
  end
end

# Core records are translated together. Keys identify records across editions and
# become fragment IDs for home topics; presentation order is the YAML order.
RECORD_FIELDS = {
  "home" => {
    "topics" => %w[title detail],
    "education_records" => %w[institution degree],
    "skill_records" => %w[name detail],
    "study_records" => %w[label title detail]
  }
}.freeze

def check_record_keys(catalog, lang, errors)
  RECORD_FIELDS.each do |page, groups|
    groups.each do |group, required|
      path = "pages.#{page}.#{group}"
      records = catalog.dig("pages", page, group)
      unless records.is_a?(Hash)
        errors << "#{lang} #{path} must be a mapping of record IDs to fields"
        next
      end
      records.each do |id, record|
        unless id.is_a?(String) && id.match?(/\A[a-z0-9][a-z0-9_-]*\z/)
          errors << "#{lang} #{path} has an invalid record ID: #{id.inspect}"
        end
        if group == "topics" && (%w[site-content interest-title profile-name] + catalog.dig("pages", "home", "sections").keys).include?(id)
          errors << "#{lang} #{path}.#{id} conflicts with a page anchor"
        end
        unless record.is_a?(Hash)
          errors << "#{lang} #{path}.#{id} must be a mapping"
          next
        end
        required.each do |field|
          value = record[field]
          unless value.is_a?(String) && !value.strip.empty?
            errors << "#{lang} needs text for #{path}.#{id}.#{field}"
          end
        end
      end
    end
  end
end

config = YAML.safe_load_file("_config.yml", aliases: true)
navigation = YAML.safe_load_file("_data/navigation.yml")
languages = navigation.fetch("languages").map { |item| item.fetch("lang") }
abort "Duplicate language in navigation" unless languages.uniq == languages
default = config.fetch("locale")
abort "Default locale #{default} is missing" unless languages.include?(default)
catalogs = languages.to_h { |lang| [lang, YAML.safe_load_file("_data/locales/#{lang}.yml")] }

base = catalogs.fetch(default)
fields = string_fields(base).keys
sections = (base.fetch("pages").keys + navigation.fetch("main") + ["feed"]).uniq
errors = []
routes = {}
permalinks = {}
archives = {}
indexes = {}

def front_matter(file)
  yaml = File.read(file)[/\A---[ \t]*\r?\n(.*?)^---[ \t]*\r?$/m, 1]
  return {} unless yaml
  YAML.safe_load(yaml, permitted_classes: [Date, Time]) || {}
end

Dir.glob("_pages/**/*.{md,html,xml,json}").each do |file|
  page = front_matter(file)
  if page["layout"] == "blog-search"
    url = page.fetch("permalink")
    errors << "#{file} uses an unregistered search language" unless languages.include?(page["lang"])
    errors << "Duplicate search route #{url}" if permalinks.key?(url)
    permalinks[url] = file
    indexes[url] = page["lang"]
    next
  end
  key = page["layout"] == "language-feed" ? "feed" : page["translation_key"]
  next unless sections.include?(key)
  lang = page.fetch("lang")
  url = page.fetch("permalink")
  errors << "#{file} has an unregistered language #{lang}" unless languages.include?(lang)
  errors << "Duplicate route for #{lang}/#{key}" if routes.key?([lang, key])
  errors << "Permalink #{url} is used by #{file} and #{permalinks[url]}" if permalinks.key?(url)
  archives[lang] = url if key == "blog"
  routes[[lang, key]] = page.fetch("layout")
  permalinks[url] = file
end

# All languages share the default archive index. Keep checking any legacy endpoints.
archives.each do |lang, url|
  path = "#{url}search.json"
  next unless lang == default || indexes.key?(path)
  errors << "#{lang} needs a matching search index at #{path}" unless indexes[path] == lang
end

# Catch ambiguous edition choices before they reach navigation, feeds and search.
editions = {}
originals = {}
Dir.glob("_posts/**/*.{md,markdown,html}").each do |file|
  next if config.fetch("exclude", []).include?(file)
  post = front_matter(file)
  next if post["published"] == false
  lang = post.fetch("lang", default)
  if !languages.include?(lang)
    errors << "#{file} uses unregistered language #{lang}"
    next
  end
  category = post.fetch("blog_category", "essays")
  errors << "#{file} has an unknown category #{category}" unless catalogs[lang].dig("pages", "blog", "categories", category)
  if (url = post["permalink"])
    errors << "#{file} shares #{url} with #{permalinks[url]}" if permalinks.key?(url)
    permalinks[url] = file
  end
  key = post["translation_key"]
  next unless key
  errors << "#{file} duplicates #{editions[[lang, key]]} for #{lang}/#{key}" if editions.key?([lang, key])
  editions[[lang, key]] = file
  next unless post["original"] == true
  errors << "#{file} and #{originals[key]} both claim to be original for #{key}" if originals.key?(key)
  originals[key] = file
end

# Optional entries may exist in just one language. The two editions share section anchors.
about_entries = YAML.safe_load_file("_data/about_entries.yml")
abort "_data/about_entries.yml must map section IDs to language records" unless about_entries.is_a?(Hash)
about_entries.each do |key, editions|
  unless editions.is_a?(Hash)
    errors << "about_entries.#{key} must group its records by language"
    next
  end
  editions.each do |lang, records|
    errors << "about_entries.#{key} has an unregistered language #{lang}" unless languages.include?(lang)
    unless records.is_a?(Array) && records.all? { |entry| entry.is_a?(Hash) && entry["title"].is_a?(String) && !entry["title"].strip.empty? }
      errors << "about_entries.#{key}.#{lang} must be a list of entries with titles"
    end
  end
end

about_order = navigation.fetch("about_sections")
known_sections = about_entries.keys + %w[overview education interests skills study]
unless about_order.uniq == about_order && (about_order - known_sections).empty?
  errors << "navigation.about_sections must contain only known section IDs without duplicates"
end

catalogs.each do |lang, catalog|
  headings = catalog.dig("pages", "home", "sections")
  unless headings.is_a?(Hash) && headings.keys.sort == known_sections.sort
    errors << "#{lang} pages.home.sections must name each built-in and optional section"
  end
  check_record_keys(catalog, lang, errors)
  entries = string_fields(catalog)
  (fields - entries.keys).each { |key| errors << "#{lang} is missing #{key}" }
  (entries.keys - fields).each { |key| errors << "#{lang} has an unmatched key #{key}" }
  entries.each do |key, value|
    errors << "#{lang} has no translation for #{key}" unless value.is_a?(String) && !value.strip.empty?
  end
  navigation.fetch("main").each do |key|
    errors << "#{lang} needs a navigation label for #{key}" unless catalog.fetch("nav").key?(key)
  end
  sections.each do |key|
    layout = routes[[lang, key]]
    errors << "#{lang} needs a page for #{key}" unless layout
    if layout && layout != routes[[default, key]]
      errors << "#{lang}/#{key} must use the same layout as #{default}/#{key}"
    end
  end
end

abort errors.join("\n") unless errors.empty?
puts "#{languages.size} languages, #{sections.size} routes per language, #{fields.size} translation keys verified."
