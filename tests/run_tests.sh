#!/usr/bin/env bash
# Fixture based checks for bin/tomlcheck.
set -u

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
checker="$root/bin/tomlcheck"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0

report() {
	local label=$1
	local ok=$2
	if [ "$ok" -eq 1 ]; then
		pass=$((pass + 1))
		printf 'ok   %s\n' "$label"
	else
		fail=$((fail + 1))
		printf 'FAIL %s\n' "$label"
	fi
}

contains() {
	printf '%s' "$2" | grep -Fq -- "$1"
}

cat >"$tmp/valid.toml" <<'TOML'
title = "nightly cron"
[server]
port = 8080
host = "localhost"
[server.tls]
enabled = true
TOML

cat >"$tmp/duplicate.toml" <<'TOML'
[server]
port = 8080
port = 9090
TOML

cat >"$tmp/broken.toml" <<'TOML'
[server
port = 8080
name = "unclosed
TOML

out=$("$checker" "$tmp/valid.toml" 2>&1)
code=$?
[ "$code" -eq 0 ]
report "valid file exits 0" $?

out=$("$checker" "$tmp/duplicate.toml" 2>&1)
code=$?
[ "$code" -eq 1 ]
report "duplicate file exits 1" $?
contains "duplicate key 'port'" "$out"
report "duplicate key named" $?
contains "3: duplicate key" "$out"
report "duplicate line number" $?

out=$("$checker" "$tmp/broken.toml" 2>&1)
code=$?
[ "$code" -eq 1 ]
report "broken file exits 1" $?
contains "closing bracket" "$out"
report "broken header reported" $?
contains "unbalanced quotes" "$out"
report "unbalanced value reported" $?

out=$("$checker" --quiet "$tmp/valid.toml" 2>&1)
code=$?
[ "$code" -eq 0 ]
report "quiet run exits 0" $?
if printf '%s' "$out" | grep -Fq 'ok   '; then
	report "quiet run hides ok lines" 0
else
	report "quiet run hides ok lines" 1
fi

out=$("$checker" --nope 2>&1)
code=$?
[ "$code" -eq 2 ]
report "unknown flag exits 2" $?

out=$("$checker" "$tmp/missing.toml" 2>&1)
code=$?
[ "$code" -eq 1 ]
report "missing file exits 1" $?

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
