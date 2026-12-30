#!/usr/bin/env bash
# Runs a tool that needs a window (stills, films, the frame time probe), then checks what it saved.
#   tools/render.sh <tool> --out=<folder> [--size=1280x800] [--limit=<seconds>] [--fps=<fixed>] [the tool's own arguments]
#   tools/render.sh haul_shots --out=/tmp/night --film --weather=clear
# Renders take turns: one at a time on this machine, whichever worktree or session starts them. Each compiles every script,
# imports (shaders too, when a .glsl or .glslinc has changed), and opens a window behind the others with a throwaway HOME, so
# real saves are never touched. It's stopped after --limit seconds (900).
# Beside the pictures it leaves render.log and views.csv, the triangles and draw calls of each. A film becomes film.mp4 and sheet.jpg.
# What an earlier render left in the folder goes first: the stills its render.log names, its views.csv and, for a film, the old one.
# Exits with 1 if the tool failed, ran out of time or saved nothing, a script or shader has an error, or a still is the wrong size,
# blank or the same as another.
# On Linux without a display, put xvfb-run in front.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
. tools/turn.sh

tool=${1:-}
if [ ! -f "tools/$tool.tscn" ]; then
	echo "There's no tools/$tool.tscn. The tools are: $(cd tools && echo *.tscn | sed 's/\.tscn//g')" >&2
	exit 1
fi
shift
size=1280x800 limit=900 fps=60 out="" film="" args=()
[ "$tool" = perf_probe ] && fps=""
for arg in "$@"; do
	case $arg in
		--size=*) size=${arg#*=} ;;
		--limit=*) limit=${arg#*=} ;;
		--fps=*) fps=${arg#*=} ;;
		--out=*)
			out=${arg#*=}
			case $out in /*) ;; *) out="$OLDPWD/$out" ;; esac
			args+=("--out=$out") ;;
		*)
			case $arg in --film*) film=1 fps=30 ;; esac
			args+=("$arg") ;;
	esac
done
if [ -z "$out" ]; then
	echo "Say where the pictures go: --out=<folder>" >&2
	exit 1
fi
case $out in *.png) folder=$(dirname "$out") ;; *) folder=$out ;; esac
mkdir -p "$folder" || exit 1
case $folder in
	"$PWD"/*)  # Or Godot imports the stills; but it would hide a folder of the game's own
		if [ -z "$(git ls-files -co --exclude-standard -- "$folder")" ]; then
			touch "$folder/.gdignore"
		elif [ ! -e "$folder/.gdignore" ]; then
			echo "$folder holds the project's own files: choose another folder" >&2
			exit 1
		fi ;;
esac

columns="view,triangles,draw_calls"
run=$(mktemp -d)
log="$folder/render.log"
marker="$run/engine.log"  # On Godot's command line, so the one started here can be told from any other
watchdog="" opening=""
is_ours() { grep -qF "$windowed" override.cfg 2>/dev/null; }
tidy() {
	pkill -f "$marker" 2>/dev/null
	for started in $watchdog $opening $job; do
		kill "$started" 2>/dev/null
	done
	is_ours && rm -f override.cfg
	rm -rf "$run"
}
windowed="; tools/render.sh wrote this, and takes it away once its window is open"
trap tidy EXIT
trap 'pkill -f "$marker"; sleep 1; exit 130' INT TERM HUP  # The second is for a Godot that was only just opening

clear_the_last_render() {
	local line path
	[ -f "$folder/render.log" ] && head -1 "$folder/render.log" | grep -q "^Godot Engine" || return 0
	while IFS= read -r line; do
		path=${line#STILL * * * * }
		[ "$(dirname "$path")" = "$folder" ] && rm -f "$path"
	done < <(grep "^STILL " "$folder/render.log")
	[ -n "$film" ] && rm -rf "$folder/frames" "$folder/film.mp4" "$folder/sheet.jpg"
}

take_a_turn "$tool" || exit 1

[ "$folder" = "$out" ] && clear_the_last_render
if [ -n "$film" ] && [ -n "$(ls -d "$folder/frames" "$folder/film.mp4" "$folder/sheet.jpg" 2>/dev/null)" ]; then
	echo "$folder has a film or frames that no render here left: move them, or choose another folder" >&2
	exit 1
fi
if [ -f "$folder/views.csv" ]; then
	if [ "$(head -1 "$folder/views.csv")" != "$columns" ]; then
		echo "$folder/views.csv isn't from a render: move it, or choose another folder" >&2
		exit 1
	fi
	rm -f "$folder/views.csv"
fi

import_all "$run/import.log" || exit 1
# A scene whose script doesn't compile sits there until its time is up
scripts=()
while IFS= read -r -d '' script; do
	[ -f "$script" ] && scripts+=("$script")
done < <(git ls-files -co --exclude-standard -z -- '*.gd' ':!addons/**' ':!tests/fast/**' ':!tests/slow/**' ':!tests/game_suite.gd')
if ! HOME="$run" limited 120 godot --headless --path . -s res://tests/lint.gd -- "${scripts[@]}" >"$run/lint.log" 2>&1 || grep -q "SCRIPT ERROR" "$run/lint.log"; then
	grep -A 2 "SCRIPT ERROR\|Failed to load" "$run/lint.log"
	echo "== It doesn't compile"
	exit 1
fi

# The project starts full screen, and --windowed alone doesn't always win
if [ -e override.cfg ] && ! is_ours; then
	echo "override.cfg is in the way: move it first" >&2
	exit 1
fi
printf '%s\n[display]\nwindow/size/mode=0\n' "$windowed" >override.cfg

show=(godot)
if [ "$(uname)" = Darwin ]; then  # In the background, so it doesn't take the focus
	show=(open -g -n -W -a Godot --env "HOME=$run" --stdout "$log" --stderr "$log" --args)
fi
: >"$log"
started=$SECONDS since=$(date +%s)
stop_after "$limit" "$marker"
(
	for ((i = 0; i < 100; i++)); do
		[ -s "$log" ] && break
		sleep 0.2
	done
	is_ours && rm -f override.cfg
) 9>&- &
opening=$!
HOME="$run" "${show[@]}" --windowed --resolution "$size" --disable-vsync --audio-driver Dummy ${fps:+--fixed-fps "$fps"} \
	--log-file "$marker" --path "$PWD" "res://tools/$tool.tscn" -- "${args[@]}" >>"$log" 2>&1 &
wait $!
took=$((SECONDS - started))

faults=()
grep -q "^ALL DONE" "$log" || faults+=("$tool never finished")
((took >= limit)) && faults+=("it was stopped after $limit s")
while IFS= read -r fault; do
	faults+=("$fault")
done < <(faults_in_log "$log")
grep -q "at: push_error" "$log" && faults+=("$(grep -B 1 "at: push_error" "$log" | head -1)")

if [ -n "$film" ] && [ -f "$folder/frames/00000.jpg" ]; then
	frames=$(find "$folder/frames" -name '*.jpg' | wc -l)
	limited 900 ffmpeg -y -v error -framerate "$fps" -i "$folder/frames/%05d.jpg" -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart "$folder/film.mp4" &&
		limited 300 ffmpeg -y -v error -i "$folder/film.mp4" -vf "select=not(mod(n\,$((frames / 30 + 1)))),scale=480:-1,tile=5x6" -frames:v 1 -q:v 3 "$folder/sheet.jpg" &&
		rm -rf "$folder/frames" || faults+=("ffmpeg couldn't make the film; its frames are in $folder/frames")
	limited 900 ffmpeg -i "$folder/film.mp4" -vf "freezedetect=n=0.0001:d=1,blackdetect=d=1:pix_th=0.02" -f null - >"$run/film.log" 2>&1
	grep -q " ${size}[ ,]" "$run/film.log" || faults+=("the film isn't $size")
	grep -q "freeze_start" "$run/film.log" && faults+=("the film freezes at $(grep -o "freeze_start: .*" "$run/film.log" | cut -d' ' -f2 | tr '\n' ' ')s")
	grep -q "black_start" "$run/film.log" && faults+=("the film goes black: $(grep -o "black_start.*" "$run/film.log" | head -1)")
elif [ -n "$film" ]; then
	faults+=("there's no film")
elif ! grep -q "^STILL " "$log"; then
	faults+=("it took no stills")
fi

if grep -q "^STILL " "$log"; then
	{
		echo "$columns"
		sed -n 's/^STILL [^ ]* [^ ]* triangles=\([0-9]*\) draws=\([0-9]*\) \(.*\)$/\3,\1,\2/p' "$log" | sed 's/.*\///'
	} >"$folder/views.csv"
	HOME="$run" limited 300 godot --headless --path . -s res://tools/check_stills.gd -- "--size=$size" "--log=$log" "--since=$since" >"$run/check.log" 2>&1 ||
		faults+=("$(grep "BAD STILL\|SCRIPT ERROR" "$run/check.log")")
fi

grep -vE '^(STILL |ALL DONE|$|Godot Engine|Metal |Vulkan |OpenGL )|ObjectDB instances|at: cleanup' "$log" | head -60
stills=$(grep -c "^STILL " "$log")
echo "== $tool: $stills stills in $took s, in $folder"
((stills)) && tail -n +2 "$folder/views.csv" | sort -t, -k2,2 -rn | head -1 | awk -F, '{ print "== Most to draw: " $1 ", " $2 " triangles, " $3 " draw calls" }'
((${#faults[@]})) || exit 0
printf '== FAILED: %s\n' "${faults[@]}"
exit 1
