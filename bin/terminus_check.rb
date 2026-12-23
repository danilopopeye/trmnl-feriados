# frozen_string_literal: true

# Renders the Terminus export the way Terminus does, with its own renderer (the superfluid gem)
# and the answers pinned in tests/fixtures, and fails when a value is missing or its sanitizer
# strips markup. trmnlp test runs the stock Liquid filters, so it cannot see a filter that only
# fails on Terminus.
#
# Needs the gems superfluid, sanitize and timecop.
# Usage: ruby bin/terminus_check.rb

require "json"
require "net/http"
require "sanitize"
require "superfluid"
require "timecop"
require "tmpdir"
require "yaml"

root = File.expand_path("..", __dir__)
fixtures = File.join(root, "tests/fixtures")
failures = []
check = lambda do |label, ok, detail = nil|
  puts "#{ok ? 'ok  ' : 'FAIL'}  #{label}#{!ok && detail ? " (#{detail})" : ''}"
  failures << label unless ok
end

# Terminus has no time zone: it reads 'now' from the server's clock. Frozen on a date the
# fixtures cover, so the poll asks for the years they hold.
Timecop.freeze(Time.utc(2026, 12, 22, 12))

Dir.mktmpdir("trmnl-feriados-check") do |dir|
  system("ruby", File.join(root, "bin/terminus_export.rb"), dir, exception: true)
  configuration = YAML.safe_load_file(File.join(dir, "configuration.yml"))
  template = File.read(File.join(dir, "template.html.liquid"))
  renderer = Superfluid::Renderer.new

  # The context Terminus hands the template: the field values it saved, and each polled line as source_N.
  context = { "extension" => { "values" => configuration.dig("data", "values"), "label" => configuration["label"], "css_classes" => "" } }

  poll = renderer.call(configuration.dig("exchanges", 0, "template"), context)
  check.call("the poll url resolves", !poll.match?(/\{\{|\{/), poll)
  poll.split("\n").each.with_index(1) do |url, index|
    year = url[/ano=(\d{4})/, 1] || "2026"
    state = url[/estado=([a-z]{2})/i, 1]&.downcase
    path = File.join(fixtures, "#{[state, year].compact.join('-')}.json")
    path = File.join(fixtures, "nacionais-#{year}.json") unless File.exist?(path)
    context["source_#{index}"] = JSON.parse(File.read(path))
  end

  html = renderer.call(template, context)
  unresolved = html.scan(/.{0,60}(\{\{|\{%).{0,60}/).first(3)
  check.call("no Liquid is left unresolved", unresolved.empty?, unresolved.inspect)
  check.call("the next holiday and its countdown render",
             html.match?(%r{<div class="pf-name"[^>]*>\s*[^<]*\S}) && html.match?(%r{<div class="pf-count">\s*[^<]*\S[^<]*</div>}))
  check.call("the list shows the six holidays that follow", html.scan('<div class="pf-next-name"').size == 6)
  # A filter that fails under Terminus leaves the element it filled blank; the rule is the only one meant to be empty.
  empty = html.scan(/<(\w+)[^>]*\bclass="([^"]*)"[^>]*>\s*<\/\1>/).map { |_, klass| klass.split.first } - %w[pf-rule]
  check.call("no element with a class is empty", empty.empty?, empty.inspect)

  # A failed poll: Terminus hands no answer over, and the view says so.
  down = renderer.call(template, context.merge("source_1" => nil, "source_2" => nil))
  check.call("a failed poll shows the notice", down.include?("Sem dados de feriados"))

  # The sanitizer of Terminus (app/aspects/sanitizer.rb): RELAXED deep-merged with its config/sanitize.yml.
  uri = URI("https://raw.githubusercontent.com/usetrmnl/terminus/HEAD/config/sanitize.yml")
  response = Net::HTTP.get_response(uri)
  yaml = response.is_a?(Net::HTTPSuccess) ? YAML.unsafe_load(response.body) : nil
  puts "config/sanitize.yml #{yaml ? 'fetched from the Terminus repository' : 'unreachable: the RELAXED defaults apply'}"
  relaxed = Sanitize::Config::RELAXED
  config = if yaml
             Sanitize::Config.merge(relaxed,
                                    css: { properties: relaxed[:css][:properties] | yaml.dig("css", "properties") },
                                    elements: relaxed[:elements] | yaml["elements"],
                                    attributes: relaxed[:attributes].merge(yaml["attributes"]))
           else
             relaxed
           end
  clean = Sanitize.fragment(html, config)
  tally = ->(markup) { markup.scan(/<(\w+)[\s>]/).map { |match| match.first }.tally }
  before = tally.call(html)
  after = tally.call(clean)
  lost = before.reject { |tag, count| after[tag] == count }
  check.call("the sanitizer keeps every element", lost.empty?, lost.inspect)
  check.call("the sanitizer keeps the style block", html[/<style>.*?<\/style>/m] == clean[/<style>.*?<\/style>/m])
end

puts failures.empty? ? "all checks passed" : "#{failures.size} check(s) failed"
exit(failures.empty? ? 0 : 1)
