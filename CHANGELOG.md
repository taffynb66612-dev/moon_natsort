# Changelog

All notable changes to `moon_natsort` are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- `Options.descending` field (default `false`) and `Options::new(ignore_case~, descending~)` helper constructor while preserving backward-compatible `Options::default()`.
- Full-featured CLI in `cmd/main` supporting `-r`/`--reverse`, `-i`/`--ignore-case`, combined short flags (`-ri`, `-ir`), `-h`/`--help`, `--` end-of-options marker, and `-` for standard input.
- Asynchronous line-by-line input from standard input and one or more files using MoonBit core (`moonbitlang/core/async/fs`, `async/stdio`, `async/io`, `env`), with automatic CRLF stripping and optional leading UTF-8 BOM stripping.
- 107 deterministic tests (94 library tests + 13 whitebox tests in `cmd/main/cli_wbtest.mbt`) covering edge cases, option combinations, table-driven real-world datasets, sort stability, idempotence, permutation invariance, and strict weak ordering laws (reflexivity, antisymmetry, transitivity).
- Bilingual Chinese/English documentation in `README.md` with complete ordering rules, 10 comparison examples, comparison with `cli/sort -V`, CLI usage examples, and full API reference.
- GitHub Actions workflow `.github/workflows/stable_check.yml` verifying `moon check --deny-warn --target all`, `moon fmt`, `moon info`, and `moon test --target all` on Linux and Windows. The manual macOS workflow uses the same checks.

### Fixed
- Merged parallel implementations. Scan runs on demand and use stable sorting for all three sorting APIs, including the 256-record regression case.
- Switched non-digit text-run comparison from `String::compare` (MoonBit shortlex, length-first) to `StringView::lexical_compare` so text runs of different lengths (e.g., `"file1.txt"` vs `"img3.png"`, `"aardvark"` vs `"b"`) follow true lexicographic order consistently with `compare_ignore_ascii_case`.
- Refined chunk splitting and comparison to use zero-copy UTF-16 surrogate-safe `StringView` slices, explicit digit-vs-text band ordering, empty/identical fast paths, and normalized `-1 / 0 / 1` return values.

## [0.1.0] - 2026-12-25

### Added
- Initial pure MoonBit natural sorting library (`compare`, `sorted`, `sort_in_place`, `sorted_by_key`, `Options::{ ignore_case }`) with zero third-party dependencies and MIT license.
- Initial `cmd/main` demo entry point and 11 baseline unit tests.
