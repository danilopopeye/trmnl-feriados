# frozen_string_literal: true

# Writes the Terminus (the Ruby BYOS, github.com/usetrmnl/terminus) import format for
# this plugin into a directory: configuration.yml and template.html.liquid.
#
# Terminus keeps one Liquid template and its own configuration keys. In that template
# the field values live under extension.values and each polled answer arrives as
# source_1, source_2, ...; src/shared.liquid already branches on `extension` for that.
#
# Usage: bin/terminus_export.rb DIR

require "fileutils"
require "yaml"

dir = ARGV.fetch(0) { abort "usage: bin/terminus_export.rb DIR" }
root = File.expand_path("..", __dir__)
src = File.join(root, "src")

settings = YAML.safe_load_file(File.join(src, "settings.yml"))
fields = Array(settings["custom_fields"]).reject { |field| field["field_type"] == "author_bio" }

minutes = settings["refresh_interval"].to_i
interval, unit =
  if minutes >= 1440 then [minutes / 1440, "day"]
  elsif minutes >= 60 then [minutes / 60, "hour"]
  else [minutes, "minute"]
  end

# Terminus renders the poll template with extension.values, not with bare field names.
poll_template = settings["polling_url"].to_s.gsub(
  "{% if estado != blank %}&estado={{ estado }}{% endif %}",
  "{% if extension.values.estado != blank %}&estado={{ extension.values.estado }}{% endif %}"
)

# Terminus reads each field value from data.values, falling back to the field default, so
# the archive carries the values the plugin is developed with (from .trmnlp.yml) and the
# defaults for the rest.
values = begin
  YAML.safe_load_file(File.join(root, ".trmnlp.yml")).fetch("custom_fields", {})
rescue Errno::ENOENT
  {}
end
field_values = fields.to_h { |field| [field["keyname"], field["default"]] }
               .merge(values.transform_keys(&:to_s))
               .transform_values { |value| value.nil? ? "" : value }

configuration = {
  "version" => "1.0.0",
  "name" => "proximo-feriado",
  "label" => settings["name"],
  "description" => settings["description"],
  "mode" => "light",
  "kind" => "poll",
  "tags" => [],
  "static_body" => nil,
  "fields" => fields,
  "data" => { "values" => field_values },
  "interval" => interval,
  "unit" => unit,
  "days" => [],
  "last_day_of_month" => false,
  "start_at" => "2026-01-01T12:00:00+00:00",
  "exchanges" => [{ "headers" => {}, "verb" => "get", "template" => poll_template, "body" => {} }]
}

# Terminus wraps the full view the way its own recipe importer does: shared markup first,
# then the view inside the screen element. Its sanitizer strips data: image urls, so the
# embedded calendar icon becomes an inline svg there, drawn with the shapes and
# attributes the sanitizer keeps (stroke, fill, and size through the style attribute).
ICON = <<~SVG
  <svg class="image image-stroke" style="width: 24px; height: 24px">
    <rect x="3" y="5" width="18" height="16" rx="2" fill="none" stroke="#000" stroke-width="2" stroke-linejoin="round"/>
    <path d="M3 10h18" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round"/>
    <path d="M8 3v4M16 3v4" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round"/>
    <rect x="7" y="14" width="3" height="3" fill="#000" stroke="none"/>
  </svg>
SVG
view = File.read(File.join(src, "full.liquid"))
          .sub(%r{^\s*<img class="image image-stroke" src="\{\{ calendar_icon \}\}">\n}) { "\n#{ICON}\n" }
          .gsub("trmnl.plugin_settings.instance_name", "extension.label")
template = [
  File.read(File.join(src, "shared.liquid")),
  "<div class=\"{{ extension.css_classes }}\">\n  <div class=\"view view--full\">\n",
  view,
  "  </div>\n</div>"
].join("\n\n")

FileUtils.mkdir_p(dir)
File.write(File.join(dir, "configuration.yml"), YAML.dump(configuration))
File.write(File.join(dir, "template.html.liquid"), template)
