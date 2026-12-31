#!/bin/sh
# appimage-icon.sh PID APP_ID: copies the icon that an open AppImage carries, for it to outlive its window, and tells where. Nothing if it is not one.
set -eu
inside=$(tr '\0' '\n' <"/proc/$1/environ" 2>/dev/null | sed -n 's/^APPDIR=//p' | head -n 1)
[ -n "$inside" ] && [ -s "$inside/.DirIcon" ] || exit 0
folder="$XDG_RUNTIME_DIR/umbriel-edit-icons"
mkdir -p "$folder"
cp -L --no-preserve=mode "$inside/.DirIcon" "$folder/$2"
echo "$folder/$2"
