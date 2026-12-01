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

config = YAML.safe_load_file("_config.yml", aliases: true)
navigation = YAML.safe_load_file("_data/navigation.yml")
languages = navigation.fetch("languages").map { |item| item.fetch("lang") }
abort "Duplicate language in navigation" unless languages.uniq == languages
default = config.fetch("locale")
abort "Default locale #{default} is missing" unless languages.include?(default)
catalogs = languages.to_h { |lang| [lang, YAML.safe_load_file("_data/locales/#{lang}.yml")] }

base = catalogs.fetch(default)
fields = string_fields(base).keys
sections = [*base.fetch("pages").keys, "feed"]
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

catalogs.each do |lang, catalog|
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
