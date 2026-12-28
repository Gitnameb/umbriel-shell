# Repositories and packages.
. "$(dirname "$0")/../common.sh"

step "Adding the repositories" "Añadiendo los repositorios"
run apt-get update || fail "Without connection to the repositories of Debian. Check the network and /etc/apt/sources.list." \
    "Sin conexión con los repositorios de Debian. Revisa la red y /etc/apt/sources.list."
apt_install ca-certificates wget
if ! apt-cache policy | grep -q 'n=trixie-backports.*\|a=stable-backports'; then
    put /etc/apt/sources.list.d/debian-backports.sources <<'END'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie-backports
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
END
fi
# These come from the backports, and each one has others of its family, also in 32 bits for Steam. All have to be of the same version,
# or apt refuses to install what needs them.
put /etc/apt/preferences.d/umbriel-edit <<'END'
# Written by the installer of umbriel-edit. Without this, Steam or Nautilus could not be installed.
Package: src:mesa:any src:libdrm:any src:wayland:any src:wayland-protocols:any src:libxkbcommon:any src:libinput:any src:pixman:any src:libdisplay-info:any src:wlroots:any
Pin: release n=trixie-backports
Pin-Priority: 500
END
# As in the documentation of Umbriel: https://docs.noctalia.dev/umbriel/
if ! grep -qs 'pkg.noctalia.dev' /etc/apt/sources.list.d/*; then
    download=$(mktemp -d)
    run wget -q -P "$download" https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb https://pkg.noctalia.dev/deb/noctalia-trixie.sources \
        || fail "The repository of Noctalia does not answer. Try again later." "El repositorio de Noctalia no responde. Prueba más tarde."
    run dpkg -i "$download/nickh-archive-keyring.deb"
    run install -m 644 "$download/noctalia-trixie.sources" /etc/apt/sources.list.d/noctalia-trixie.sources
    rm -rf "$download"
fi
run apt-get update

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
