# Liquid pitfalls

Rules for the Liquid in this plugin. The two mechanical ones are errors for `theme-check` (strict parsing, run by `bin/check`); the rest are judgement calls no linter covers.

## Compute, then use

**checked** Every filter chain runs left to right on the whole result so far, and every tag parses filters greedily. Three shapes that look right and are not:

- A filter inside a condition: `{% if list_html | strip == '' %}` parses as `{% if list_html %}` and is always true for a non-empty string. `theme-check` rejects it. Assign to a variable first, then compare: `{% assign clean = list_html | strip %}{% if clean == '' %}`.
- A filter inside a lookup: `{{ weekday_short[dow | date: '%w'] }}` renders empty. `theme-check` rejects it. Assign the index first.
- A variable argument followed by more filters: `{{ label | append: today | date: '%d' }}` runs `date` on the whole string so far. Valid syntax, so no linter sees it; assign each piece, then combine them.

The rule behind the three: **assign every piece that needs a filter, then use the pieces.** One filter per expression.

## Scope

An `{% assign %}` inside a `{% for %}` or `{% capture %}` lives only inside that block: it accumulates across the iterations of its loop and is gone after `{% endfor %}`. Three patterns this plugin uses instead of reading a loop variable afterwards:

- A flag set before the loop and flipped inside it (`found`) picks the first match inside a `{% capture %}`.
- A count comes from capturing one character per item (`upcoming_marks`, then `| size`).
- A running total that only the loop needs (`shown`) stays inside it.

## Markup

- Logic lives in `src/shared.liquid`, which branches on `extension` so the same code serves TRMNL and Terminus; the views only render. When a view needs the list loop, it repeats it; keep the copies identical, partials (`{% render %}`) are avoided because BYOS support for them is uncertain.
- Captured HTML is never output through a variable (`{{ captured_html }}`): some Liquid engines escape it. Render markup where it is written.
- Use only standard Shopify filters (`where`, `sort`, `first`, `size`, `concat`, `compact`, `date`, `plus`, `minus`, `divided_by`, `slice`, `split`, `default`, `upcase`, `append`). `group_by`, `where_exp`, `days_ago`, `break` exist in trmnl-liquid or Jekyll and are not guaranteed on BYOS.
- `polling_url` holds `date: '%Y'`, so it needs double quotes in `settings.yml`, and a select's stored value is lowercase (`sp`), which the API accepts.

## Framework (3.4.7) notes

- There is no plain `.border` class; `border--h-*`/`border--v-*` draw one 1px side each, and `outline` is rounded. A square frame is a black padded box around a white one (`bg--black p--1` around `bg--white`).
- Font weight tops at 700 (`text--bold`); `.value` starts at 450 and `.title` at 400.
- `label--gray` becomes a dot pattern on 1-bit; small gray text needs `1bit:text--black` or plain black.
- `divider` is a 1px themed line (dotted on 1-bit); a solid rule is `bg--black h--[3px]`.
- A grid track grows with the min-content of its cell: a huge `value` widens the tile over the next column. Size the value to the cell.
- `class="flex flex--col"` centers its children by default; add `flex--left text--left` to align left, and `h--full` on a grid cell to top-align its content.
