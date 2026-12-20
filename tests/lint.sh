#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

scripts=()
while IFS= read -r -d '' script; do
	scripts+=("$script")
done < <(git ls-files -z -- '*.gd' ':!addons/**')

lint_home=$(mktemp -d)
trap 'rm -rf "$lint_home"' EXIT

status=0
HOME="$lint_home" godot --headless --path . --script res://tests/lint.gd -- "${scripts[@]}" >"$lint_home/lint.log" 2>&1 || status=$?
cat "$lint_home/lint.log"
if ((status)) || grep -q '^SCRIPT ERROR:' "$lint_home/lint.log"; then
	exit 1
fi
