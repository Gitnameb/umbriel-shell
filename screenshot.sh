#!/bin/sh
# Takes a screenshot of the whole screen, or of the area chosen with the mouse with "region". Saves it and copies it.
set -eu
folder="$(xdg-user-dir PICTURES)/Screenshots"
mkdir -p "$folder"
file="$folder/$(date +%Y-%m-%d_%H-%M-%S).png"
if [ "${1:-}" = region ]; then
    area=$(slurp) || exit 0
    grim -g "$area" "$file"
else
    grim "$file"
fi
wl-copy --type image/png < "$file"
notify-send -a Screenshot -i "$file" "$(basename "$file")" "$folder"
