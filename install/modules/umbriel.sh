# Installs Umbriel: its package if "$umbriel" is one, or else compiling the source code that it has. Any of them can be an address.
. "$(dirname "$0")/../common.sh"
is_packaged() { dpkg-query -W -f '${Status}' umbriel-edit 2>/dev/null | grep -q ' installed$'; }
# What a previous one, compiled here, had and the package does not.
remove_compiled() {
    [ -f "$state/files" ] || return 0
    [ -n "${DRY:-}" ] || dpkg -L umbriel-edit > "$state/packaged"
    while IFS= read -r file; do
        case "$file" in /usr/local/*) [ -n "${DRY:-}" ] || grep -qxF -- "$file" "$state/packaged" || rm -f -- "$file" ;; esac
    done < "$state/files"
    run rm -f "$state/packaged"
    run rm -f "$state/files"
}

case "$umbriel" in
    *.deb)
        step "Installing Umbriel, already compiled" "Instalando Umbriel, ya compilado"
        # "apt" reads it as its own user, which cannot enter the folders of the person.
        copy=$(mktemp -d)
        chmod 755 "$copy"
        case "$umbriel" in
            *://*)
                run wget -q -P "$copy" "$umbriel" || {
                    rm -rf "$copy"
                    fail "It could not be downloaded: $umbriel. What there was stays. It can be compiled with --build." \
                        "No se pudo descargar: $umbriel. Lo que había sigue igual. Se puede compilar con --build."
                }
                ;;
            *) cp "$umbriel" "$copy/" ;;
        esac
        run apt-get install -y --no-install-recommends --allow-downgrades --reinstall "$copy/${umbriel##*/}" || {
            rm -rf "$copy"
            fail "The package of Umbriel cannot be installed here. What there was stays. It can be compiled instead." \
                "El paquete de Umbriel no se puede instalar aquí. Lo que había sigue igual. Se puede compilar."
        }
        rm -rf "$copy"
        remove_compiled
        exit 0
        ;;
esac

step "Installing what is needed to compile" "Instalando lo necesario para compilar"
# They stay, for the updates.
apt_install g++ meson ninja-build pkg-config git libeis-dev libtomlplusplus-dev nlohmann-json3-dev libcairo2-dev libpango1.0-dev \
    libgdk-pixbuf-2.0-dev libudev-dev liblcms2-dev libjemalloc-dev libegl-dev libgles-dev libgbm-dev \
    libxcb1-dev libxcb-icccm4-dev libxcb-ewmh-dev libxcb-shape0-dev libxcb-randr0-dev
# Those that Debian 13 has too old, or does not have.
apt_new \
    libwlroots-0.20-dev libwayland-dev wayland-protocols libdrm-dev libinput-dev libxkbcommon-dev libdisplay-info-dev libpixman-1-dev

step "Compiling Umbriel (it takes some minutes)" "Compilando Umbriel (tarda unos minutos)"
if [ -n "${DRY:-}" ]; then
    printf '  + meson setup, compile, install: %s -> /usr/local\n' "$umbriel"
    exit 0
fi
# As the user, in folders kept so that updates only download and compile what changes.
home=$(getent passwd "$user" | cut -d: -f6)
build="$home/.cache/umbriel-edit/build"
as_user() { runuser -u "$user" -- env HOME="$home" "$@"; }
case "$umbriel" in
    *://*)
        source="$home/.cache/umbriel-edit/source"
        [ "$(as_user git -C "$source" remote get-url origin 2>/dev/null)" = "$umbriel" ] || rm -rf "$source"
        {
            if [ -d "$source" ]; then
                as_user git -C "$source" fetch -q --depth 1 origin "$umbriel_branch" && as_user git -C "$source" reset -q --hard FETCH_HEAD
            else
                as_user git clone -q --depth 1 -b "$umbriel_branch" "$umbriel" "$source"
            fi
        } || fail "It could not be downloaded: $umbriel" "No se pudo descargar: $umbriel"
        umbriel=$source
        ;;
esac
# Each compiler process takes up to 650 MB.
jobs=$(awk '/MemAvailable/{print int($2 / 900000)}' /proc/meminfo)
[ "$jobs" -ge 1 ] || jobs=1
[ "$jobs" -le "$(nproc)" ] || jobs=$(nproc)
if [ "$(cat "$build/.source" 2>/dev/null || true)" != "$umbriel" ]; then
    rm -rf "$build"
fi
if [ ! -f "$build/build.ninja" ]; then
    as_user mkdir -p "$build"
    # shellcheck disable=SC2086 # One word per option.
    as_user meson setup "$build" "$umbriel" $UMBRIEL_OPTIONS
    echo "$umbriel" | as_user tee "$build/.source" >/dev/null
fi
as_user nice meson compile -C "$build" -j "$jobs"

step "Installing Umbriel" "Instalando Umbriel"
! is_packaged || apt-get remove -y umbriel-edit
meson install -C "$build" --no-rebuild --quiet
# For uninstall.sh.
meson introspect --installed "$build" | python3 -I -c 'import json, sys; print("\n".join(json.load(sys.stdin).values()))' > "$state/files"
name_session /usr/local/share/wayland-sessions/umbriel.desktop
