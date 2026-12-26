#!/bin/bash
# Reading konfig.toml from shell scripts (source this file):
#
#   . scripts/konfig.sh
#   konfig_get  FILE TABLE KEY [DEFAULT]     one value, strings without their quotes; TABLE is "" for a key outside any table
#   konfig_list FILE TABLE KEY               the elements of an array, one per line
#
# The same files are read by the compiler (compiler/konfig.toml), by `kite build` (a project's konfig.toml) and by std.konfig.
_konfig_scan() { # FILE TABLE KEY -> the raw value (comment removed), exit 1 when the key is missing
  awk -v t="$2" -v k="$3" '
    function trim(s) { sub(/^[ \t\r]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
    function strip(s,   i, c, q, o) { q = 0; o = ""; for (i = 1; i <= length(s); i++) { c = substr(s, i, 1);
        if (c == "\"") q = !q; if (c == "#" && !q) break; o = o c } return trim(o) }
    { line = strip($0) }
    line == "" { next }
    substr(line, 1, 1) == "[" && substr(line, length(line), 1) == "]" && substr(line, 1, 2) != "[[" { cur = trim(substr(line, 2, length(line) - 2)); next }
    { eq = index(line, "="); if (eq < 2) next
      if (cur == t && trim(substr(line, 1, eq - 1)) == k) { v = trim(substr(line, eq + 1))
        while (substr(v, 1, 1) == "[" && substr(v, length(v), 1) != "]" && (getline nxt) > 0) v = v " " strip(nxt)
        print v; found = 1; exit } }
    END { exit found ? 0 : 1 }' "$1"
}
konfig_get() {
  local v; v="$(_konfig_scan "$1" "$2" "$3")" || { printf '%s\n' "${4:-}"; return 0; }
  case "$v" in \"*\") v="${v#\"}"; v="${v%\"}" ;; esac
  printf '%s\n' "$v"
}
konfig_list() {
  local v; v="$(_konfig_scan "$1" "$2" "$3")" || return 0
  v="${v#[}"; v="${v%]}"
  printf '%s' "$v" | awk 'BEGIN { RS = ","; q = 0 } { gsub(/^[ \t\r\n]+|[ \t\r\n]+$/, ""); if ($0 != "") { sub(/^"/, ""); sub(/"$/, ""); print } }'
}
