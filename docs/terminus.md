# Terminus

[Terminus](https://github.com/usetrmnl/terminus) is the Ruby BYOS; it imports plugins in its own archive, which `bin/terminus_export.rb` writes from `src/` (the mapping lives in that script). What the script cannot tell you:

## The archive

A flat zip with `configuration.yml` and `template.html.liquid`. Terminus keeps **one** template per extension and wraps it itself when importing a recipe; the exporter mimics that: `shared.liquid` first, then `full.liquid` inside `<div class="{{ extension.css_classes }}"><div class="view view--full">`. The smaller views are not used there.

`name` is unique per user: to re-import, delete the extension first, or the import fails as a duplicate. `version` is any semver.

## What the template sees

- `extension.values.<keyname>`: each custom field's value, falling back to the field's `default`. `src/shared.liquid` reads `extension.values` instead of `trmnl.plugin_settings.custom_fields_values` when `extension` exists.
- `source_1`, `source_2`, …: the parsed answers of the exchange, one per url in its `template` (the rendered template is split on whitespace). For this API each is a bare array, not `{"data": [...]}`.
- No `trmnl.*` namespace and no user time zone: "today" comes from the server clock (`'now' | date`).
- The poll `template` is Liquid rendered with the same context, so the field reference there is `extension.values.estado`.

## The sanitizer

Rendered markup goes through the `sanitize` gem with `RELAXED` plus `config/sanitize.yml` of Terminus:

- `style` elements, `script`, `svg` and its shapes (`rect`, `path`, `line`, …) are allowed, with their stroke and fill attributes; `data-*` attributes are kept.
- `img src` accepts `http`, `https` and relative urls only: a `data:` url is stripped. The calendar icon is an inline `<svg>` there, sized through the `style` attribute because `width`/`viewBox` on `<svg>` are not allowed attributes.
- CSS properties are filtered by a long allow-list; everything this plugin uses passes.

## Schedule

`unit` is `minute`, `hour`, `day`, `week` or `month` (`none` for no schedule); `interval` is its count and `start_at` (RFC 3339) fixes the time of day. The exporter maps `refresh_interval` in minutes to the largest unit that divides it.
