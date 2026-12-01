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
  "home" => {"topics" => %w[title detail]},
  "cv" => {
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
        if group == "topics" && %w[site-content interests interest-title profile-name].include?(id)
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
Dir.glob("_pages/**/*.{md,html,xml}").each do |file|
  yaml = File.read(file)[/\A---\s*\n(.*?)^---\s*$/m, 1]
  next unless yaml
  page = YAML.safe_load(yaml, permitted_classes: [Date, Time]) || {}
  key = page["layout"] == "language-feed" ? "feed" : page["translation_key"]
  next unless sections.include?(key)
  lang = page.fetch("lang")
  url = page.fetch("permalink")
  errors << "#{file} has an unregistered language #{lang}" unless languages.include?(lang)
  errors << "Duplicate route for #{lang}/#{key}" if routes.key?([lang, key])
  errors << "Permalink #{url} is used by #{file} and #{permalinks[url]}" if permalinks.key?(url)
  routes[[lang, key]] = page.fetch("layout")
  permalinks[url] = file
end

# Optional CV records may exist in just one language. Their section labels are shared.
cv_sections = YAML.safe_load_file("_data/cv_sections.yml")
abort "_data/cv_sections.yml must map section IDs to language records" unless cv_sections.is_a?(Hash)
cv_sections.each do |key, editions|
  unless editions.is_a?(Hash)
    errors << "cv_sections.#{key} must group its records by language"
    next
  end
  editions.each do |lang, records|
    errors << "cv_sections.#{key} has an unregistered language #{lang}" unless languages.include?(lang)
    errors << "cv_sections.#{key}.#{lang} must be a list" unless records.is_a?(Array)
  end
end

catalogs.each do |lang, catalog|
  cv_headings = catalog.dig("pages", "cv", "sections")
  unless cv_headings.is_a?(Hash) && cv_headings.keys.sort == cv_sections.keys.sort
    errors << "#{lang} pages.cv.sections must name the sections in _data/cv_sections.yml"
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
