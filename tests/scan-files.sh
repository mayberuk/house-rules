#!/usr/bin/env bash
set -euo pipefail

scanner=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/scan-files.sh
cd "$(mktemp -d)"
export OFF='' EXCLUDE=''

workflow=.github/workflows/bad.yml
copy=generated/copy.sh
newline_copy=$'generated/line\nbreak.sh'
space_copy=' local/copy.sh'
sibling_copy=generated-old/copy.sh
piped_run=.github/workflows/piped.yml
plain_run=.github/workflows/plain.yml

mkdir -p .github/workflows generated generated-old ' local'
cat > "$workflow" <<'YAML'
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - run: echo hello
YAML
printf '%s\n' 'writer | grep -q x' > "$copy"
cp "$copy" "$newline_copy"
cp "$copy" "$space_copy"
cp "$copy" "$sibling_copy"
for name in "$piped_run" "$plain_run"; do
  cat > "$name" <<'YAML'
jobs:
  build:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    steps:
      - run: |
YAML
done
printf '%s\n' '          echo start' '          writer | grep -q x' >> "$piped_run"
printf '%s\n' '          grep -q x file.txt' >> "$plain_run"

scan() {
  if (($#)); then
    printf '%s\0' "$@"
  fi | bash "$scanner"
}

check() {
  local name=$1 count=$2 warning=$3 output
  local -a lines
  shift 3

  if ! output=$(scan "$@" 2>&1); then
    printf '%s: scan failed\n%s\n' "$name" "$output" >&2
    exit 1
  fi

  mapfile -t lines <<<"$output"
  if [[ ${lines[0]} == "house-rules: $count files to check" ]]; then
    if [[ -z $warning && ${#lines[@]} == 1 ]]; then
      return
    fi
    if [[ -n $warning && ${#lines[@]} == 2 && ${lines[1]} == "$warning"* ]]; then
      return
    fi
  fi

  printf '%s: expected %s files and %s\n%s\n' "$name" "$count" "${warning:-no warning}" "$output" >&2
  exit 1
}

EXCLUDE=generated check 'hidden workflow, missing file, excluded folder' 1 \
  "::warning file=$workflow,line=2,endLine=6,title=job-without-time-limit::" \
  "$workflow" missing.sh "$copy"
check 'empty file list' 0 ''
OFF=job-without-time-limit check 'a rule not named in OFF still reports' 2 \
  "::warning file=$copy,line=1,endLine=1,title=early-exit-reader::" "$workflow" "$copy"
EXCLUDE=generated/ check 'folder exclusion keeps its sibling' 1 \
  "::warning file=$sibling_copy,line=1,endLine=1,title=early-exit-reader::" "$copy" "$sibling_copy"
check 'shell in a run block' 1 \
  "::warning file=$piped_run,line=8,endLine=8,title=early-exit-reader::" "$piped_run"
check 'unpiped first line of a run block' 1 '' "$plain_run"
check 'newline in filename' 1 \
  '::warning file=generated/line%0Abreak.sh,line=1,endLine=1,title=early-exit-reader::' "$newline_copy"
check 'included shell file' 1 \
  "::warning file=$copy,line=1,endLine=1,title=early-exit-reader::" "$copy"
EXCLUDE=$'missing\ngenerated/*.sh' check 'multiline exclude patterns' 0 '' "$copy" "$newline_copy"
EXCLUDE=' local' check 'leading space in exclusion' 0 '' "$space_copy"
OFF='early-exit-reader job-without-time-limit' check 'multiple disabled rules' 2 '' "$workflow" "$copy"

printf '%s\n' 'scan-files: 11 cases passed'
