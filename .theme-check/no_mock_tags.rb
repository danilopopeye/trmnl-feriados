# frozen_string_literal: true

# theme-check 1.15 (its latest release) registers the Shopify theme tags (form, render,
# section, schema, ...) in Liquid through Liquid::Template.register_tag, deprecated in
# favor of Environment#register_tag, and Liquid prints a deprecation for it. This plugin
# uses none of those tags, and theme-check only registers them when it parses its first
# file, so the registration is switched off here beforehand. bin/check loads this file
# through RUBYOPT.
require "theme_check"

ThemeCheck::Tags.register_tags = false
