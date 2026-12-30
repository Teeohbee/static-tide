#!/usr/bin/env bash
# Plays the game with simulated players and writes what it measured to reports/evaluation/<when>/report.md.
#   tools/evaluate.sh          whole games at four skills, and random pressing: some minutes
#   tools/evaluate.sh quick    three nights each: about a minute
#   tools/evaluate.sh screen   only what's on the screen: under a minute, kept in reports/evaluation-screen
#   tools/evaluate.sh --newcomer [--hidden]   five players who see only stills, as Claude with no tools: uses your Claude
#                              allowance. --hidden takes the hints and prompts away, to check that it's them being measured.
# Two small windows open behind the others to photograph every screen.
# Exits with 1 if anything missed its limit. Set JOBS to change how many games run at once.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

if [ "${1:-}" = --game ]; then
	name=$2
	shift 2
	mkdir -p "$RUN_DIR/$name"
	HOME="$RUN_DIR/$name" perl -e 'alarm shift; exec @ARGV' "$LONGEST" godot --headless --fixed-fps 60 --path . \
		res://tools/evaluate/whole_game.tscn -- "--out=$OUT/$name.json" "$@" >"$OUT/$name.log" 2>&1
	echo "$name finished ($?) after ${SECONDS}s"
	exit 0
fi

if [ "${1:-}" = --screen ]; then
	part=$2
	show=(godot)
	see=(--headless --fixed-fps 60)
	if [ "$part" != big ]; then
		see=(--windowed --resolution 640x400 --fixed-fps 60)  # Or she rocks to a different place each run
		# In the background, so it doesn't take the focus
		[ "$(uname)" = Darwin ] && show=(open -g -n -W -a Godot --env "HOME=$RUN_DIR/screen-$part" --stdout "$OUT/screen-$part.log" --stderr "$OUT/screen-$part.log" --args)
	fi
	. tools/turn.sh
	mkdir -p "$RUN_DIR/screen-$part"
	marker="$RUN_DIR/screen-$part/engine.log"  # On its command line, so only this Godot is stopped
	stop_after "$SCREEN_LONGEST" "$marker"
	HOME="$RUN_DIR/screen-$part" "${show[@]}" "${see[@]}" --quit-after 40000 --log-file "$marker" --path "$PWD" \
		res://tools/evaluate/screen_check.tscn -- "--out=$OUT" "--part=$part" >>"$OUT/screen-$part.log" 2>&1
	echo "screen-$part finished ($?) after ${SECONDS}s"
	kill "$watchdog" 2>/dev/null
	((SECONDS >= SCREEN_LONGEST)) && echo "screen-$part was stopped after $SCREEN_LONGEST s" >>"$RUN_DIR/faults"
	faults_in_log "$OUT/screen-$part.log" | sed "s/^/screen-$part: /" >>"$RUN_DIR/faults"
	exit 0
fi

if [ "${1:-}" = --newcomer-game ]; then
	name=newcomer-$2
	shift 2
	stills="$OUT/$name"
	. tools/turn.sh
	marker="$RUN_DIR/$name/engine.log"
	stop_after "$NEWCOMER_LONGEST" "$marker"
	mkdir -p "$RUN_DIR/$name" "$stills"
	show=(godot)
	[ "$(uname)" = Darwin ] && show=(open -g -n -W -a Godot --env "HOME=$RUN_DIR/$name" --stdout "$OUT/$name.log" --stderr "$OUT/$name.log" --args)
	HOME="$RUN_DIR/$name" "${show[@]}" --windowed --resolution 640x400 --audio-driver Dummy --fixed-fps 60 --log-file "$marker" --path "$PWD" \
		res://tools/evaluate/held_game.tscn -- "--out=$stills" "--turns=$TURNS" ${HIDDEN:+--hide-hints} >>"$OUT/$name.log" 2>&1 &
	held=$!
	limited "$NEWCOMER_LONGEST" python3 tools/evaluate/newcomer.py "$stills" "$OUT/$name.json" ${HIDDEN:+--hidden} --model "$MODEL"
	wait "$held"
	kill "$watchdog" 2>/dev/null
	exit 0
fi

games="average:1 average:2 average:3 first_timer:1 first_timer:2 practised:1 holds_on:1" wanders="1 2" nights=25 wander=1200 LONGEST=900 lifts=8
[ "${1:-}" = quick ] && games="average:1 first_timer:1 practised:1 holds_on:1" wanders=1 nights=3 wander=300 LONGEST=150 lifts=2
folder=reports/evaluation
[ "${1:-}" = screen ] && games="" wanders="" folder=reports/evaluation-screen
newcomers=""
if [ "${1:-}" = --newcomer ]; then
	games="" wanders="" folder=reports/evaluation-newcomer
	newcomers=$(seq "${RUNS:-5}")
	[ "${2:-}" = --hidden ] && HIDDEN=1 folder=reports/evaluation-newcomer-hidden
fi
export HIDDEN=${HIDDEN:-} TURNS=${TURNS:-150} MODEL=${MODEL:-sonnet}
last=$(ls -1d $folder/*/results.json 2>/dev/null | tail -1)
OUT="$PWD/$folder/$(date +%Y-%m-%d-%H%M%S)"
RUN_DIR=$(mktemp -d)
export OUT RUN_DIR LONGEST SCREEN_LONGEST=${SCREEN_LONGEST:-600} NEWCOMER_LONGEST=${NEWCOMER_LONGEST:-3600}
trap 'rm -rf "$RUN_DIR"' EXIT
trap '[ -n "$job" ] && kill "$job"; pkill -f "$RUN_DIR"; exit 130' INT TERM HUP
mkdir -p "$OUT"
. tools/turn.sh
take_a_turn "the evaluation" || exit 1  # Its windows would slow another worktree's renders, and be slowed by them
touch "$folder/.gdignore"  # Or Godot imports the stills
cores=$(nproc 2>/dev/null || sysctl -n hw.ncpu)

import_all "$RUN_DIR/import" || exit 1
# A scene whose script doesn't compile sits there until its time is up
if ! limited 120 godot --headless --path . --script res://tests/lint.gd -- tools/evaluate/*.gd >"$RUN_DIR/lint" 2>&1 || grep -q "SCRIPT ERROR" "$RUN_DIR/lint"; then
	cat "$RUN_DIR/lint"
	echo "== It doesn't compile"
	exit 1
fi

# Without a display there's nothing to photograph
screens="big home sea"
[ "$(uname)" != Darwin ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && screens=big
[ -n "$newcomers" ] && screens=""

{
	for part in $screens; do
		echo "--screen $part"
	done
	for game in $games; do
		echo "--game ${game/:/-} --skill=${game%:*} --seed=${game#*:} --nights=$nights"
	done
	for number in $newcomers; do
		echo "--newcomer-game $number"
	done
	for seed in $wanders; do
		echo "--game wander-home-$seed --seed=$seed --nights=1 --wander=$wander"
		echo "--game wander-sea-$seed --seed=$seed --nights=1 --wander=$wander --at-sea"
	done
} | xargs -P "${JOBS:-$((cores > 3 ? cores - 2 : 1))}" -L 1 tools/evaluate.sh

limited 900 godot --headless --path . res://tools/evaluate/report.tscn -- "--in=$OUT" "--lifts=$lifts" ${last:+"--last=$PWD/$last"} | sed -n '/^# How/,$p'
status=${PIPESTATUS[0]}
echo "$OUT/report.md"
if [ -s "$RUN_DIR/faults" ]; then
	sed 's/^/== FAILED: /' "$RUN_DIR/faults"
	status=1
fi
exit "$status"
