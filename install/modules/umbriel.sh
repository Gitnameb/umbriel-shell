# Compiles Umbriel and installs it.
. "$(dirname "$0")/../common.sh"

step "Compiling Umbriel (it takes some minutes)" "Compilando Umbriel (tarda unos minutos)"
if [ -n "${DRY:-}" ]; then
    printf '  + meson setup, compile, install: %s -> /usr/local\n' "$umbriel"
    exit 0
fi
# As the user, in a folder kept so that updates only compile what changes.
home=$(getent passwd "$user" | cut -d: -f6)
build="$home/.cache/umbriel-edit/build"
as_user() { runuser -u "$user" -- env HOME="$home" "$@"; }
# Each compiler process takes up to 650 MB.
jobs=$(awk '/MemAvailable/{print int($2 / 900000)}' /proc/meminfo)
[ "$jobs" -ge 1 ] || jobs=1
[ "$jobs" -le "$(nproc)" ] || jobs=$(nproc)
if [ "$(cat "$build/.source" 2>/dev/null || true)" != "$umbriel" ]; then
    rm -rf "$build"
fi
if [ ! -f "$build/build.ninja" ]; then
    as_user mkdir -p "$build"
    as_user meson setup "$build" "$umbriel" --buildtype=release --prefix=/usr/local -Dtests=disabled -Dharness=disabled -Dinit=systemd
    echo "$umbriel" | as_user tee "$build/.source" >/dev/null
fi
as_user nice meson compile -C "$build" -j "$jobs"

step "Installing Umbriel" "Instalando Umbriel"
meson install -C "$build" --no-rebuild --quiet
# For uninstall.sh.
meson introspect --installed "$build" | python3 -I -c 'import json, sys; print("\n".join(json.load(sys.stdin).values()))' > "$state/files"
session=/usr/local/share/wayland-sessions/umbriel.desktop
sed -i 's/^Name=.*/Name=Umbriel Edit/; s/^Comment=.*/Comment=A personal edit of Umbriel, with its own shell/' "$session"

