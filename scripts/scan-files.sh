#!/usr/bin/env bash
# Reads NUL-separated paths on standard input. OFF holds rule names, EXCLUDE one path or pattern per line.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

off=()
for rule in ${OFF:-}; do
  off+=("--off=$rule")
done

excluded() {
  local pattern
  while IFS= read -r pattern; do
    [[ -n $pattern ]] || continue
    # shellcheck disable=SC2053 # the right side is a pattern on purpose
    [[ $1 == $pattern || $1 == "${pattern%/}"/* ]] && return 0
  done <<<"${EXCLUDE:-}"
  return 1
}

files=()
while IFS= read -r -d '' file; do
  [[ -f $file ]] || continue
  excluded "$file" && continue
  files+=("$file")
done

echo "house-rules: ${#files[@]} files to check"
# ast-grep reads the whole folder when it gets no paths.
((${#files[@]})) || exit 0

printf '%s\0' "${files[@]}" |
  xargs -0 ast-grep scan -c "$root/sgconfig.yml" --no-ignore hidden "${off[@]}" --format github --
