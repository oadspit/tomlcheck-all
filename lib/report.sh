# shellcheck shell=bash
# Output helpers for tomlcheck.

report_missing() {
	local file=$1
	printf 'tomlcheck: %s: no such file\n' "$file" >&2
}

report_file() {
	local file=$1
	local status=$2
	local quiet=$3
	local entry=""
	if [ "$status" -eq 0 ]; then
		if [ "$quiet" -eq 0 ]; then
			printf 'ok   %s (%d keys)\n' "$file" "${#scan_seen[@]}"
		fi
		return 0
	fi
	printf 'fail %s\n' "$file"
	for entry in "${scan_errors[@]}"; do
		printf '  error   %s\n' "$entry"
	done
	for entry in "${scan_warnings[@]}"; do
		printf '  warning %s\n' "$entry"
	done
	return 1
}

report_summary() {
	local total=$1
	local failed=$2
	local strict=$3
	if [ "$failed" -eq 0 ]; then
		if [ "$strict" -eq 0 ] || [ "$scan_warn_total" -eq 0 ]; then
			printf 'checked %d file(s), no duplicate keys\n' "$total"
			return 0
		fi
		printf 'checked %d file(s), %d warning(s) under strict mode\n' "$total" "$scan_warn_total" >&2
		return 1
	fi
	printf 'checked %d file(s), %d with problems\n' "$total" "$failed" >&2
	return 1
}
