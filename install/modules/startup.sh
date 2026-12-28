# The menu of GRUB is only shown with more than one system in the computer.
. "$(dirname "$0")/../common.sh"

menu="$(dirname "$0")/../../boot-menu.sh"
now=$(sh "$menu" state)
if [ -z "$now" ]; then
    say "This computer does not start with GRUB." "Este equipo no arranca con GRUB."
    exit 0
fi
step "Startup" "Arranque"
# Whether the time or the style are not the ones that Debian brings.
is_changed() {
    (
        . /etc/default/grub
        for more in /etc/default/grub.d/*.cfg; do [ ! -e "$more" ] || . "$more"; done
        [ "${GRUB_TIMEOUT:-5}" != 5 ] || [ "${GRUB_TIMEOUT_STYLE:-menu}" != menu ]
    )
}
if [ -f /etc/default/grub.d/zz-umbriel-edit.cfg ] || is_changed; then
    say "The boot menu was already chosen: it stays as it is." "El menú de arranque ya estaba elegido: se queda como está."
else
    apt_install os-prober
    run sh "$menu" set automatic
fi
