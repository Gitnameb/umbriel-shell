#!/bin/sh
# login-look.sh WALLPAPER JSON: writes what LoginLook.qml says.
folder="/var/lib/umbriel-edit/login/$(id -un)"
[ -w "$folder" ] || exit 0
umask 022
if [ -f "$1" ]; then
    cmp -s "$1" "$folder/wallpaper" || { cp -- "$1" "$folder/wallpaper.new" && chmod 644 "$folder/wallpaper.new" && mv "$folder/wallpaper.new" "$folder/wallpaper"; }
else
    rm -f "$folder/wallpaper"
fi
# With the path of the copy.
printf '%s' "$2" | python3 -I -c 'import json, os, sys
look, copy = json.load(sys.stdin), sys.argv[1] + "/wallpaper"
look["wallpaper"] = copy if os.path.exists(copy) else ""
print(json.dumps(look))' "$folder" > "$folder/shell.json.new" && mv "$folder/shell.json.new" "$folder/shell.json"
