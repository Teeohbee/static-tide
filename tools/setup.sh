#!/usr/bin/env bash
# Makes a fresh clone or worktree ready to lint, test and render: installs gdUnit4, then imports.
#   tools/setup.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

limited() { perl -e 'alarm shift; exec @ARGV or exit 127' "$@"; }  # $1 seconds, the rest a command

log=$(mktemp)
trap 'rm -f "$log"' EXIT
if [ ! -f addons/gdUnit4/plugin.cfg ]; then
	limited 300 godot --headless -s plug.gd install >"$log" 2>&1  # Exits 255 even when it works
	if [ ! -f addons/gdUnit4/plugin.cfg ]; then
		cat "$log"
		echo "gd-plug didn't install gdUnit4" >&2
		exit 1
	fi
fi
if ! limited 900 godot --headless --path . --import >"$log" 2>&1 || grep -q "SCRIPT ERROR" "$log"; then
	cat "$log"
	echo "The import failed" >&2
	exit 1
fi
echo "Ready: gdUnit4 is installed and everything is imported"
