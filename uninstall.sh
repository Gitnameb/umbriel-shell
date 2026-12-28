#!/bin/sh
# Removes what install.sh put in the system. The packages, the shell and the configuration of each person stay.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
. "$here/install/common.sh"
state=/usr/local/share/umbriel-edit
if [ "${1:-}" != --system ]; then
    [ -f "$state/files" ] || dpkg -s umbriel-edit >/dev/null 2>&1 || fail "It is not installed." "No está instalado."
    say "Umbriel Edit and its login screen will be removed. Your files, the packages and ~/shell stay. Continue? [y/N]" \
        "Se quitarán Umbriel Edit y su pantalla de inicio de sesión. Tus archivos, los paquetes y ~/shell se quedan. ¿Continuar? [s/N]"
    read -r answer
    case "$answer" in [yYsS]*) ;; *) exit 0 ;; esac
    as_root /bin/sh "$here/uninstall.sh" --system
    step "Done. It applies on the next start." "Listo. Se aplica en el próximo arranque."
    exit 0
fi

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
if dpkg -s umbriel-edit >/dev/null 2>&1; then
    apt-get remove -y umbriel-edit
    # It takes away with it the folders that are left empty.
    mkdir -p /usr/local/bin /usr/local/lib /usr/local/share
fi
if [ -f "$state/files" ]; then
    while IFS= read -r file; do
        case "$file" in /usr/local/*) rm -f -- "$file" ;; esac
    done < "$state/files"
fi
find /usr/local/share/umbriel -depth -type d -empty -delete 2>/dev/null || true
if [ -f /etc/default/grub.d/zz-umbriel-edit.cfg ]; then
    rm -f /etc/default/grub.d/zz-umbriel-edit.cfg /var/lib/umbriel-edit/boot-menu
    update-grub || true
fi
if [ -f "$state/greetd.before" ]; then
    systemctl disable greetd.service || true
    cp "$state/greetd.before" /etc/greetd/config.toml
fi
rm -f /etc/systemd/user.conf.d/20-umbriel-edit.conf
# The network stays with NetworkManager; its previous file is kept.
[ ! -f "$state/interfaces.before" ] || mv "$state/interfaces.before" /etc/network/interfaces.before-umbriel-edit
rm -rf "$state"
