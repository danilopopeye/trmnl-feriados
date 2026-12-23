# Changelog

All notable changes to Próximo Feriado will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-22

### Added

- The next Brazilian holiday, national or from a chosen state, with a countdown in days on a calendar card, followed by the holidays that come after it; optional points such as Carnaval join the list on request
- The current and the next year are polled, so New Year's Day follows the last holiday of the year even before the next year was polled
- Today's date and the scope of the next holiday in the title bar
- Import archive for Terminus, the self-hosted BYOS, written by `bin/package` next to the TRMNL archive
- CI with the publishable recipe checks of trmnlp and a render check of the Terminus export, and a tag-driven release pipeline with a signed build provenance attestation

### Fixed

- Every view draws cleanly in dark mode and on a portrait screen
- The countdown of the main holiday and the date of New Year's Day render on Terminus, whose `append` filter takes a string only
