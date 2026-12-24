#!/usr/bin/env ruby
# frozen_string_literal: true

# Checks that the Terminus export still carries what it rewrites from other files:
# bin/terminus_export.rb replaces the poll url's field reference and the title bar
# icon by matching exact text in settings.yml and full.liquid, so a change there can
# break the export in silence. Run by bin/check.

require "liquid"
require "tmpdir"
require "yaml"

root = File.expand_path("..", __dir__)
Dir.mktmpdir do |dir|
  system(File.join(root, "bin", "terminus_export.rb"), dir, exception: true)
  configuration = YAML.safe_load_file(File.join(dir, "configuration.yml"))
  template = File.read(File.join(dir, "template.html.liquid"))

  failures = []
  check = lambda { |ok, message| failures << message unless ok }

  required = %w[version name label description mode kind tags fields data interval unit days
                last_day_of_month start_at exchanges]
  check.call((required - configuration.keys).empty?, "configuration.yml lacks: #{(required - configuration.keys).join(', ')}")

  exchange = configuration.dig("exchanges", 0, "template").to_s
  fields = configuration["fields"]
  render = lambda do |estado|
    context = { "extension" => { "values" => { "estado" => estado }, "fields" => fields } }
    Liquid::Template.parse(exchange).render(context).split
  end
  urls = render.call("sp")
  check.call(urls.size == 2 && urls.all? { it.include?("estado=sp") }, "poll template with a state: #{urls.inspect}")
  urls = render.call(nil)
  check.call(urls.size == 2 && urls.none? { it.include?("estado=") }, "poll template without a state: #{urls.inspect}")

  check.call(template.include?('<svg class="image image-stroke"'), "template.html.liquid lacks the inline calendar icon")
  check.call(!template.include?("<img"), "template.html.liquid still has an <img>: its data: url would be stripped")
  check.call(template.include?("{{ next_eyebrow | default: extension.label }}"), "template.html.liquid lacks the Terminus label fallback")

  if failures.any?
    warn failures.map { |failure| "terminus export: #{failure}" }
    exit 1
  end
  puts "terminus export ok"
end
