#!/bin/bash
# compare.sh <folder of shots> : <name>-pair.jpg for each still, reference on the left, Godot on the right
root="$(cd "$(dirname "$0")/../.." && pwd)/reference/ward/gold-ink-package/screenshots"
for shot in "$1"/*.png; do
  name=$(basename "$shot" .png)
  ref="$root/wide/$name.jpg"; [ -f "$ref" ] || ref="$root/views/$name.jpg"
  [ -f "$ref" ] || continue
  ffmpeg -nostdin -loglevel error -y -i "$ref" -i "$shot" -filter_complex \
    "[0]scale=1920:1080[a];[1]scale=1920:1080[b];[a][b]hstack" -frames:v 1 -q:v 3 "$1/$name-pair.jpg" &
done
wait
