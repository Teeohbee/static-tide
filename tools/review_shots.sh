#!/usr/bin/env bash
# Takes the look review's three sets of stills, so a change's "after" lines up with the review's "before":
#   night/  every ward shot at 21:00      day/  the same at 13:00      foot/  the on-foot shots at 21:00
# All with pad glyphs and a mid-game wallet.
#   tools/review_shots.sh OUT_DIR [extra screenshot args, e.g. --only=foot]
# On Linux without a display, prefix with xvfb-run (see README).
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:?usage: tools/review_shots.sh OUT_DIR [args]}
shift
shoot() {  # $1 subfolder, rest screenshot args
	local dir=$1; shift
	godot --path . res://tools/screenshot.tscn -- --out="$out/$dir" --pad "$@"
}
case " $* " in
	*" --only=foot "*|*" --set=foot "*) shoot foot --hour=21 "$@" ;;
	*)
		shoot night --hour=21 "$@"
		shoot day --hour=13 "$@"
		shoot foot --hour=21 --only=foot "$@"
		;;
esac
