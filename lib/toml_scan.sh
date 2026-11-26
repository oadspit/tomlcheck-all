# shellcheck shell=bash
# Scanner helpers for tomlcheck. Sourced by bin/tomlcheck.

declare -a scan_errors=()
declare -a scan_warnings=()
declare -A scan_seen=()
declare -A scan_tables=()
scan_warn_total=0

trim() {
	local text=$1
	text=${text#"${text%%[![:space:]]*}"}
	text=${text%"${text##*[![:space:]]}"}
	printf '%s' "$text"
}

strip_comment() {
	local line=$1
	local out=""
	local quote=""
	local ch=""
	local i=0
	while [ "$i" -lt "${#line}" ]; do
		ch=${line:i:1}
		if [ -n "$quote" ]; then
			out+=$ch
			if [ "$ch" = "$quote" ]; then
				quote=""
			fi
		elif [ "$ch" = '"' ] || [ "$ch" = "'" ]; then
			quote=$ch
			out+=$ch
		elif [ "$ch" = "#" ]; then
			break
		else
			out+=$ch
		fi
		i=$((i + 1))
	done
	printf '%s' "$out"
}

normalize_table() {
	local name=$1
	name=${name//[[:space:]]/}
	name=${name#.}
	name=${name%.}
	printf '%s' "$name"
}

normalize_key() {
	local key=$1
	key=$(trim "$key")
	case "$key" in
	\"*\") key=${key#\"}; key=${key%\"} ;;
	\'*\') key=${key#\'}; key=${key%\'} ;;
	esac
	printf '%s' "$key"
}

check_value() {
	local value=$1
	local double=0
	local single=0
	local ch=""
	local i=0
	while [ "$i" -lt "${#value}" ]; do
		ch=${value:i:1}
		if [ "$ch" = '\' ]; then
			i=$((i + 2))
			continue
		fi
		if [ "$ch" = '"' ]; then
			double=$((double + 1))
		elif [ "$ch" = "'" ]; then
			single=$((single + 1))
		fi
		i=$((i + 1))
	done
	[ $((double % 2)) -eq 0 ] && [ $((single % 2)) -eq 0 ]
}

scan_file() {
	local file=$1
	local table=""
	local lineno=0
	local raw=""
	local line=""
	local key=""
	local value=""
	local slot=""
	scan_errors=()
	scan_warnings=()
	scan_seen=()
	scan_tables=()
	while IFS= read -r raw || [ -n "$raw" ]; do
		lineno=$((lineno + 1))
		line=$(strip_comment "$raw")
		line=$(trim "$line")
		[ -z "$line" ] && continue
		if [ "${line:0:1}" = "[" ]; then
			if [ "${line: -1}" != "]" ]; then
				scan_errors+=("$lineno: table header is missing a closing bracket")
				continue
			fi
			table=$(normalize_table "${line:1:${#line}-2}")
			if [ -z "$table" ]; then
				scan_errors+=("$lineno: empty table name")
				continue
			fi
			if [ -n "${scan_tables[$table]:-}" ]; then
				scan_warnings+=("$lineno: table [$table] appears more than once")
			fi
			scan_tables[$table]=1
			continue
		fi
		case "$line" in
		*=*) ;;
		*)
			scan_errors+=("$lineno: expected key = value")
			continue
			;;
		esac
		key=$(normalize_key "${line%%=*}")
		value=$(trim "${line#*=}")
		if [ -z "$key" ]; then
			scan_errors+=("$lineno: missing key before =")
			continue
		fi
		if [ -z "$value" ]; then
			scan_errors+=("$lineno: missing value for '$key'")
			continue
		fi
		if ! check_value "$value"; then
			scan_errors+=("$lineno: unbalanced quotes in value for '$key'")
			continue
		fi
		slot="$table|$key"
		if [ -n "${scan_seen[$slot]:-}" ]; then
			scan_errors+=("$lineno: duplicate key '$key' in [${table:-root}]")
		else
			scan_seen[$slot]=$lineno
		fi
	done <"$file"
	scan_warn_total=$((scan_warn_total + ${#scan_warnings[@]}))
	if [ "${#scan_errors[@]}" -gt 0 ]; then
		return 1
	fi
	return 0
}
