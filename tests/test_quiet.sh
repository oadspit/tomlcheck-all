#!/usr/bin/env bash
# Regression test: quiet mode hides the ok line.
set -u

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

printf 'name = "nightly"\n' >"$tmp/valid.toml"
out=$("$root/bin/tomlcheck" --quiet "$tmp/valid.toml" 2>&1)

if printf '%s' "$out" | grep -Fq 'ok   '; then
	printf 'FAIL quiet mode printed an ok line\n'
	exit 1
fi

printf 'ok   quiet mode stays silent\n'
