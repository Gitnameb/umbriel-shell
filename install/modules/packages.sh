# Repositories and packages.
. "$(dirname "$0")/../common.sh"

step "Adding the repositories" "Añadiendo los repositorios"
# A Debian installed from a DVD has it as a repository, and nothing can be updated without the disc.
if grep -qsE '^deb(-src)?[[:space:]]+(\[[^]]*\][[:space:]]+)?cdrom:' /etc/apt/sources.list; then
    say "The installation disc is no longer a repository. The list that there was is in /etc/apt/sources.list.before-umbriel-edit" \
        "El disco de instalación deja de ser un repositorio. La lista que había está en /etc/apt/sources.list.before-umbriel-edit"
    run cp -n /etc/apt/sources.list /etc/apt/sources.list.before-umbriel-edit
    run sed -i -E '/^deb(-src)?[[:space:]]+(\[[^]]*\][[:space:]]+)?cdrom:/s/^/# /' /etc/apt/sources.list
fi
update() {
    run apt-get update || fail "Without connection to the repositories of Debian. Check the network and /etc/apt/sources.list." \
        "Sin conexión con los repositorios de Debian. Revisa la red y /etc/apt/sources.list."
}
update
# Installed without network it may have none. Every Debian has this package, whatever the mirror or the name that it uses.
if ! apt-cache madison base-files | grep -q 'Packages$'; then
    say "The repositories of Debian are missing: they are added." "Faltan los repositorios de Debian: se añaden."
    if is_testing; then security=; updates=; else security=1; updates=" $release-updates"; fi
    put /etc/apt/sources.list.d/umbriel-edit-debian.sources <<END
Types: deb
URIs: http://deb.debian.org/debian
Suites: $release$updates
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
${security:+
Types: deb
URIs: http://security.debian.org/debian-security
Suites: $release-security
Components: main non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
}
END
    update
fi
apt_install ca-certificates wget
if ! is_testing && ! apt-cache policy | grep -q 'n=trixie-backports.*\|a=stable-backports'; then
    put /etc/apt/sources.list.d/debian-backports.sources <<'END'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie-backports
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
END
fi
# As in the documentation of Umbriel: https://docs.noctalia.dev/umbriel/
if ! grep -qs 'pkg.noctalia.dev' /etc/apt/sources.list.d/*; then
    if is_testing; then source=noctalia-unstable.sources; else source=noctalia-trixie.sources; fi
    download=$(mktemp -d)
    run wget -q -P "$download" https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb "https://pkg.noctalia.dev/deb/$source" \
        || fail "The repository of Noctalia does not answer. Try again later." "El repositorio de Noctalia no responde. Prueba más tarde."
    run dpkg -i "$download/nickh-archive-keyring.deb"
    run install -m 644 "$download/$source" "/etc/apt/sources.list.d/$source"
    rm -rf "$download"
fi
# The applications are only installed the first time: if someone removes one, updating does not bring it back.
if [ -e /usr/local/bin/umbriel ]; then first=; else first=1; fi
# As in the documentation of Brave: https://brave.com/linux/
# Uninstalling Brave leaves its repository without the key, and then it is put again.
key=/usr/share/keyrings/brave-browser-archive-keyring.gpg
brave_repository() { grep -qs 'brave-browser-apt-release' /etc/apt/sources.list.d/*; }
if [ -n "$first" ] && { [ ! -e "$key" ] || ! brave_repository; }; then
    download=$(mktemp -d)
    if run wget -q -P "$download" https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg; then
        run install -m 644 "$download/brave-browser-archive-keyring.gpg" "$key"
        brave_repository || put /etc/apt/sources.list.d/brave-browser-release.sources <<'END'
Types: deb
URIs: https://brave-browser-apt-release.s3.brave.com
Suites: stable
Components: main
Architectures: amd64 arm64
Signed-By: /usr/share/keyrings/brave-browser-archive-keyring.gpg
END
    fi
    rm -rf "$download"
fi
run apt-get update

step "Installing the packages" "Instalando los paquetes"
# Session, graphics and sound
set -- dbus-user-session libpam-systemd polkitd pkexec xwayland \
    libgl1-mesa-dri libegl-mesa0 libgles2 mesa-vulkan-drivers mesa-va-drivers \
    pipewire-audio libasound2-plugins wireplumber rtkit xdg-desktop-portal xdg-desktop-portal-gtk
# Network, Bluetooth and hardware
set -- "$@" network-manager network-manager-openvpn network-manager-config-connectivity-debian wpasupplicant dnsmasq-base wireless-regdb bluez bluez-obexd rfkill ddcutil brightnessctl upower power-profiles-daemon
# Memories and disks, those of Windows too
set -- "$@" udisks2 ntfs-3g exfatprogs dosfstools
# What the shell and its shortcuts use
set -- "$@" python3 python3-gi libglib2.0-bin gsettings-desktop-schemas libnotify-bin sound-theme-freedesktop xdg-utils xdg-user-dirs openssl qrencode wayvnc grim slurp wl-clipboard \
    qt6-wayland qt6-image-formats-plugins qml6-module-qtquick-shapes qml6-module-qtquick-effects qml6-module-qt-labs-folderlistmodel \
    fonts-inter-variable fonts-noto-color-emoji breeze-icon-theme adwaita-icon-theme librsvg2-common
# Trash, network folders and phones in the file manager
set -- "$@" gvfs gvfs-backends
# NetworkManager starts as soon as it is installed and, without any network of its own yet, would empty the list of name servers: the rest could not
# be downloaded. This is gone when the computer starts again, which is when it takes the network over.
if ! systemctl is-active --quiet NetworkManager; then
    put /run/NetworkManager/conf.d/umbriel-edit-install.conf <<'END'
[main]
dns=none
END
fi
# Private DNS needs systemd-resolved. Not where something else already takes care of the names.
if ! dpkg -s resolvconf openresolv unbound dnsmasq stubby dnscrypt-proxy 2>/dev/null | grep -q '^Status: .* installed$'; then
    if ! systemctl is-active --quiet systemd-resolved; then
        # It also takes over as soon as it is installed, knowing no server yet: until the computer starts again, those there are.
        servers=$(sed -n 's/^nameserver[[:space:]]*//p' /etc/resolv.conf 2>/dev/null | tr '\n' ' ')
        [ -z "$servers" ] || printf '[Resolve]\nDNS=%s\n' "$servers" | put /run/systemd/resolved.conf.d/umbriel-edit-install.conf
    fi
    set -- "$@" systemd-resolved
fi
apt_install "$@"
# Those that Debian 13 has too old, or does not have.
apt_new quickshell xdg-desktop-portal-umbriel
# The terminal, the file manager, the browser and the text editor. This one goes with the piece that colors its icons, black over black without
# it, and with the terminal that it has inside. The desktop works without them: if one cannot be installed, the rest goes on.
if [ -n "$first" ]; then
    for app in foot luciole brave-origin kate libkf6iconthemes-bin konsole-kpart; do
        run apt-get install -y --no-install-recommends "$app" \
            || say "$app could not be installed. Later: sudo apt install $app" "No se pudo instalar $app. Más tarde: sudo apt install $app"
    done
fi
# Kate opens on an empty document, and not on its welcome page. The settings of each person win.
[ -e /etc/xdg/katerc ] || put /etc/xdg/katerc <<'END'
# Written by the installer of umbriel-edit.
[General]
Show welcome view for new window=false
END
# Those that open folders and links in this session, until each person chooses others in the settings. If they are removed, any other one does.
put /etc/xdg/umbriel-mimeapps.list <<'END'
[Default Applications]
inode/directory=dev.noctalia.luciole.desktop
text/plain=org.kde.kate.desktop
x-scheme-handler/http=brave-origin.desktop
x-scheme-handler/https=brave-origin.desktop
text/html=brave-origin.desktop
application/xhtml+xml=brave-origin.desktop
END
# Debian sends the programs that only know ALSA to a piece of PipeWire that the backports do not have in 32 bits, and those had no sound. PipeWire
# also answers as PulseAudio, and that piece is in both.
put /etc/alsa/conf.d/99-umbriel-edit.conf <<'END'
# Written by the installer of umbriel-edit. For the sound of programs of 32 bits.
pcm.!default {
    type pulse
    hint {
        show on
        description "Default ALSA Output (PipeWire)"
    }
}
ctl.!default {
    type pulse
}
END
