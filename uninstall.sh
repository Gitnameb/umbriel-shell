#!/bin/sh
# Removes what install.sh put in the system. The packages, the shell and the configuration of each person stay.
# uninstall.sh [--login]    --login only removes the login screen, and the one that there was before comes back
set -eu
here=$(cd "$(dirname "$0")" && pwd)
. "$here/install/common.sh"
state=/usr/local/share/umbriel-edit
# The login screen that there was comes back.
remove_login() {
    [ -f /etc/systemd/system/greetd.service.d/zz-umbriel-edit.conf ] || return 0
    rm -f /etc/systemd/system/greetd.service.d/zz-umbriel-edit.conf /etc/greetd/umbriel-edit.toml /etc/polkit-1/rules.d/49-umbriel-edit-login.rules
    rmdir /etc/systemd/system/greetd.service.d 2>/dev/null || true
    home=$(getent passwd _greetd | cut -d: -f6)
    find "${home:-/var/lib/greetd}/.config/systemd/user" -maxdepth 1 -lname /dev/null -delete 2>/dev/null || true
    rm -rf /var/lib/umbriel-edit/login "$state/login"
    before=$(cat "$state/login.before" 2>/dev/null || true)
    if [ -n "$before" ]; then
        ln -sfn "$before" /etc/systemd/system/display-manager.service
    else
        rm -f /etc/systemd/system/display-manager.service
    fi
    rm -f "$state/login.before"
    systemctl daemon-reload
}

export PATH="$PATH:/usr/sbin:/sbin"
case "${1:-}" in
    --login)
        [ -f /etc/systemd/system/greetd.service.d/zz-umbriel-edit.conf ] || fail "Our login screen is not installed." "Nuestra pantalla de inicio de sesión no está instalada."
        as_root /bin/sh "$here/uninstall.sh" --system-login
        step "Done. The previous login screen comes back on the next start." "Listo. La pantalla de inicio anterior vuelve en el próximo arranque."
        exit 0
        ;;
    --system-login)
        remove_login
        exit 0
        ;;
    "" | --system) ;;
    *) sed -n '2,3p' "$0"; exit 2 ;;
esac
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
remove_login
if [ -f "$state/greetd.before" ]; then
    systemctl disable greetd.service || true
    cp "$state/greetd.before" /etc/greetd/config.toml
fi
rm -f /etc/systemd/user.conf.d/20-umbriel-edit.conf /etc/systemd/resolved.conf.d/umbriel-edit.conf \
    /etc/polkit-1/actions/io.github.umbriel-edit.private-dns.policy /usr/local/lib/umbriel-edit/private-dns
rmdir /usr/local/lib/umbriel-edit 2>/dev/null || true
# The packages stay, and so does /etc/apt/preferences.d/umbriel-edit, which keeps their families together. It is no longer renewed.
rm -f /etc/apt/apt.conf.d/90umbriel-edit /etc/alsa/conf.d/99-umbriel-edit.conf /etc/xdg/umbriel-mimeapps.list
! grep -qs 'the installer of umbriel-edit' /etc/xdg/katerc || rm -f /etc/xdg/katerc
# The network stays with NetworkManager; its previous file is kept.
[ ! -f "$state/interfaces.before" ] || mv "$state/interfaces.before" /etc/network/interfaces.before-umbriel-edit
rm -rf "$state"
