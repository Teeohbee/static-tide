# Sourced by tools/render.sh and tools/evaluate.sh. take_a_turn waits until no other render, on this machine and in any worktree,
# is using the graphics chip. The lock goes when the last process holding it does, so one left by something killed can't block
# anybody, and everything run while holding it has a time limit.

TURN=/tmp/static-tide-render.lock
job=""  # What limited is waiting for, so that a trap can stop it

limited() {  # $1 seconds, the rest a command. In the background, or a TERM would wait for it to end
	perl -e 'alarm shift; exec @ARGV or exit 127' "$@" &
	job=$!
	wait "$job"
	local ended=$?
	job=""
	return "$ended"
}

take_a_turn() {  # $1 what for. Gives up after TURN_WAIT seconds
	local longest=${TURN_WAIT:-7200} holder
	[ -e "$TURN" ] || (umask 0; : >>"$TURN")
	exec 9>>"$TURN"
	if ! perl -MFcntl=:flock -e 'open F, ">&=9" or die; exit !flock F, LOCK_EX | LOCK_NB'; then
		holder=$(cat "$TURN")
		echo "Waiting for: $holder"
		if ! limited "$longest" perl -MFcntl=:flock -e 'open F, ">&=9" or die; exit !flock F, LOCK_EX' 2>/dev/null; then
			echo "== Gave up after $longest s: something else still has the turn, last seen as $(cat "$TURN")" >&2
			return 1
		fi
	fi
	: >"$TURN"
	echo "$1, in $PWD, process $$, since $(date +%H:%M:%S)" >&9
}

# Godot doesn't notice a changed .glslinc
import_all() {  # $1 the log
	local shaders
	shaders=$(git ls-files -co --exclude-standard -z -- '*.glsl' '*.glslinc' | xargs -0 cat 2>/dev/null | cksum)
	[ "$shaders" = "$(cat .godot/render_shaders 2>/dev/null)" ] || rm -f .godot/imported/*.glsl-*
	if ! limited 600 godot --headless --path . --import >"$1" 2>&1; then
		cat "$1"
		echo "== The import failed"
		return 1
	fi
	echo "$shaders" >.godot/render_shaders
}

stop_after() {  # $1 seconds, $2 what only our Godot has on its command line. Kill $watchdog when it's done
	perl -e 'sleep shift; exec "pkill", "-f", shift' "$1" "$2" 9>&- >/dev/null 2>&1 &
	watchdog=$!
}

faults_in_log() {  # $1 a windowed run's log. One line for each kind of fault
	local count
	count=$(grep -c "SCRIPT ERROR" "$1")
	((count)) && echo "$count script errors: $(grep -m 1 "SCRIPT ERROR" "$1")"
	count=$(grep -c "SHADER ERROR\|Shader compilation failed" "$1")
	((count)) && echo "$count shader errors: $(grep -m 1 "SHADER ERROR\|Shader compilation failed" "$1")"
	return 0
}
