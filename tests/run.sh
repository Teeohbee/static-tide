#!/usr/bin/env bash
# Runs the gdUnit4 suites headless, several at once, failing fast: no new job starts after a failure.
#   tests/run.sh          fast suites, then the slow suites if those passed
#   tests/run.sh fast     just tests/fast
#   tests/run.sh slow     just tests/slow
#   tests/run.sh res://tests/fast/test_mixing.gd   one suite (or folder)
# Set CONTINUE=1 to run everything and see every failure, and JOBS=1 to run one job at a time.
# Each job gets a throwaway HOME, which on macOS and Linux moves Godot's user://, so tests never touch the
# real save.json. --fixed-fps 60 makes every frame 1/60s of game time however fast the machine is.
# A job also fails if the game printed a script error, if gdUnit never got to its summary, or after LONGEST seconds.
set -o pipefail
cd "$(dirname "$0")/.." || exit 1

# Suites worth a job of their own, longest first; the rest share SHARED_JOBS between them.
HEAVY=(test_night_out test_home test_home_routes test_barge_hull)
SHARED_JOBS=6
LONGEST=${LONGEST:-1800}

godot_tests() {  # $1 job number, the rest suites or folders
	local home="$RUN_DIR/home-$1" reports="res://reports/job-$1" suite args=()
	shift
	mkdir -p "$home"
	for suite in "$@"; do args+=(-a "$suite"); done
	HOME="$home" perl -e 'alarm shift; exec @ARGV or exit 127' "$LONGEST" godot --headless --fixed-fps 60 --path . -s -d --remote-debug tcp://127.0.0.1:0 \
		res://addons/gdUnit4/bin/GdUnitCmdTool.gd "${args[@]}" ${CONTINUE:+-c} --ignoreHeadlessMode \
		-rd "$reports" -rc 1
}

# Godot exits with 0 when a script it needs is missing or broken, so the log has to say it all went well
is_sound() {  # $1 log
	if grep -aq "SCRIPT ERROR" "$1"; then
		echo "== The game printed $(grep -ac "SCRIPT ERROR" "$1") script errors:"
		grep -a -A 2 "SCRIPT ERROR" "$1" | head -30
		return 1
	fi
	if ! grep -aq "Overall Summary" "$1"; then
		echo "== gdUnit never ran, or never finished"
		return 1
	fi
}

# One job: $1 is its number, the rest its suites. xargs calls back into this script to run it.
if [ "${1:-}" = --job ]; then
	number=$2
	shift 2
	log="$RUN_DIR/$number.log"
	started=$SECONDS
	godot_tests "$number" "$@" >"$log" 2>&1
	status=$?
	verdict=$(is_sound "$log")
	if ((status)) || [ -n "$verdict" ]; then
		cat "$log"
		echo "$verdict"
		echo "== FAILED ($status) in $((SECONDS - started))s: $*"
		[ -n "${CONTINUE:-}" ] && exit 1
		exit 255  # tells xargs to start no more jobs
	fi
	echo "== passed in $((SECONDS - started))s: $*"
	exit 0
fi

if [ ! -d addons/gdUnit4 ]; then
	echo "gdUnit4 isn't installed. Run: tools/setup.sh" >&2
	exit 1
fi

RUN_DIR=$(mktemp -d)
export RUN_DIR
trap 'rm -rf "$RUN_DIR"' EXIT
# HOME moves user:// but also the editor settings, so import with the real HOME: it only reads res://
godot --headless --path . --import >/dev/null 2>&1

cores() { nproc 2>/dev/null || sysctl -n hw.ncpu; }

# Prints one job per line: its number, then its suites
plan() {  # $1 folder
	local suite name number=0 i=0 shared=()
	for name in "${HEAVY[@]}"; do
		[ -f "$1/$name.gd" ] && echo "$((number += 1)) res://$1/$name.gd"
	done
	for suite in "$1"/test_*.gd; do
		name=$(basename "$suite" .gd)
		[[ " ${HEAVY[*]} " == *" $name "* ]] && continue
		shared[i % SHARED_JOBS]+=" res://$suite"
		((i += 1))
	done
	for suite in "${shared[@]}"; do echo "$((number += 1))$suite"; done
}

run() {  # $1 folder
	echo "== $1"
	plan "$1" | xargs -P "${JOBS:-$(cores)}" -L 1 tests/run.sh --job
}

case "${1:-all}" in
	all) run tests/fast && run tests/slow ;;
	fast) run tests/fast ;;
	slow) run tests/slow ;;
	*) godot_tests 1 "$1" 2>&1 | tee "$RUN_DIR/1.log" && is_sound "$RUN_DIR/1.log" ;;
esac
