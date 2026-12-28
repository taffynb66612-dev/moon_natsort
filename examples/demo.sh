#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -f "$tmp/actual" "$tmp/expected"; rmdir "$tmp"' EXIT

demo() {
  local name=$1 input=$2
  shift 2
  printf '\n== %s ==\n' "$input${*:+ $*}"
  moon run cmd/main -- "$@" "examples/$input.txt" > "$tmp/actual"
  # Accept CRLF checkouts while checking the exact LF output.
  tr -d '\r' < "examples/expected/$name.txt" > "$tmp/expected"
  diff -u "$tmp/expected" "$tmp/actual"
  moon run cmd/main -- -c "$@" < "$tmp/actual"
  cat "$tmp/actual"
}

demo path assets --path-aware
demo basename assets --basename
demo versions versions
demo logs logs -iu
printf '\nAll four examples passed.\n'
