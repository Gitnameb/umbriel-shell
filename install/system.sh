#!/bin/sh
# The part of install.sh that needs root: packages, Umbriel, login screen and network.
# system.sh UMBRIEL_FOLDER USER LANG
set -eu
umbriel=$1
user=$2
export LANG="$3"
# "su" keeps the path of the user, without these.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export DEBIAN_FRONTEND=noninteractive
. "$(dirname "$0")/common.sh"
umask 022
state=/usr/local/share/umbriel-edit
mkdir -p "$state"

apt_install() {
    apt-get install -y --no-install-recommends "$@" \
        || fail "The packages could not be installed. Run the installer again once it is solved." \
                "No se pudieron instalar los paquetes. Vuelve a ejecutar el instalador cuando esté resuelto."
}

step "Adding the repositories" "Añadiendo los repositorios"
apt-get update || fail "Without connection to the repositories of Debian. Check the network and /etc/apt/sources.list." \
    "Sin conexión con los repositorios de Debian. Revisa la red y /etc/apt/sources.list."
apt_install ca-certificates wget
if ! apt-cache policy | grep -q 'n=trixie-backports.*\|a=stable-backports'; then
    cat > /etc/apt/sources.list.d/debian-backports.sources <<'END'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie-backports
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
END
fi
# As in the documentation of Umbriel: https://docs.noctalia.dev/umbriel/
if ! grep -qs 'pkg.noctalia.dev' /etc/apt/sources.list.d/*; then
    download=$(mktemp -d)
    wget -q -P "$download" https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb https://pkg.noctalia.dev/deb/noctalia-trixie.sources \
        || fail "The repository of Noctalia does not answer. Try again later." "El repositorio de Noctalia no responde. Prueba más tarde."
    dpkg -i "$download/nickh-archive-keyring.deb"
    install -m 644 "$download/noctalia-trixie.sources" /etc/apt/sources.list.d/noctalia-trixie.sources
    rm -rf "$download"
fi
apt-get update

step "Installing the packages" "Instalando los paquetes"
# Session, graphics and sound
set -- dbus-user-session libpam-systemd polkitd xwayland \
    libgl1-mesa-dri libegl-mesa0 libgles2 mesa-vulkan-drivers mesa-va-drivers \
    pipewire-audio wireplumber rtkit xdg-desktop-portal xdg-desktop-portal-gtk
# Network, Bluetooth and hardware
set -- "$@" network-manager wpasupplicant dnsmasq-base wireless-regdb bluez bluez-obexd rfkill ddcutil brightnessctl upower power-profiles-daemon
# What the shell and its shortcuts use
set -- "$@" python3 python3-gi libnotify-bin xdg-utils xdg-user-dirs openssl qrencode wayvnc grim slurp wl-clipboard \
    qt6-wayland qt6-image-formats-plugins qml6-module-qtquick-shapes qml6-module-qtquick-effects qml6-module-qt-labs-folderlistmodel \
    fonts-inter-variable fonts-noto-color-emoji breeze-icon-theme adwaita-icon-theme librsvg2-common
# Without it, graphics cards of AMD draw everything with the processor. Not everybody has its part of Debian enabled.
if grep -qi 0x1002 $(grep -l '^0x03' /sys/bus/pci/devices/*/class | sed 's/class$/vendor/') /dev/null; then
    if ! apt-cache show firmware-amd-graphics >/dev/null 2>&1; then
        cat > /etc/apt/sources.list.d/debian-firmware.sources <<'END'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie
Components: non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
END
        apt-get update
    fi
    set -- "$@" firmware-amd-graphics
fi
# The only application
set -- "$@" foot
# To compile Umbriel. They stay, for the updates.
set -- "$@" g++ meson ninja-build pkg-config git libeis-dev libtomlplusplus-dev nlohmann-json3-dev libcairo2-dev libpango1.0-dev \
    libgdk-pixbuf-2.0-dev libudev-dev liblcms2-dev libjemalloc-dev libegl-dev libgles-dev libgbm-dev \
    libxcb1-dev libxcb-icccm4-dev libxcb-ewmh-dev libxcb-shape0-dev libxcb-randr0-dev
apt_install "$@"
# Those that Debian 13 has too old, or does not have.
apt_install -t trixie-backports quickshell hyprpolkitagent xdg-desktop-portal-umbriel \
    libwlroots-0.20-dev libwayland-dev wayland-protocols libdrm-dev libinput-dev libxkbcommon-dev libdisplay-info-dev libpixman-1-dev

step "Compiling Umbriel (it takes some minutes)" "Compilando Umbriel (tarda unos minutos)"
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

step "Login screen" "Pantalla de inicio de sesión"
if [ -e /etc/systemd/system/display-manager.service ] && ! grep -qs umbriel-edit /etc/greetd/config.toml; then
    say "There is one already: choose \"Umbriel Edit\" in it." "Ya hay una: elige \"Umbriel Edit\" en ella."
else
    apt_install greetd tuigreet
    [ -e "$state/greetd.before" ] || cp /etc/greetd/config.toml "$state/greetd.before"
    install -d -o _greetd -g _greetd -m 755 /var/cache/tuigreet
    cat > /etc/greetd/config.toml <<'END'
# Written by the installer of umbriel-edit.
[terminal]
vt = 7

[default_session]
command = "tuigreet --time --remember --remember-user-session --asterisks --sessions /usr/local/share/wayland-sessions:/usr/share/wayland-sessions --cmd /usr/local/bin/start-umbriel"
user = "_greetd"
END
    systemctl enable greetd.service
    systemctl set-default graphical.target
fi

step "Network" "Red"
python3 -I "$(dirname "$0")/network.py" "$state"
systemctl enable NetworkManager.service bluetooth.service
