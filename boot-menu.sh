#!/bin/sh
# The menu of GRUB, which asks on every start which system to use.
# boot-menu.sh state       prints what is chosen and how that leaves it: "automatic hidden", for example. Nothing without GRUB
# boot-menu.sh set MODE    automatic (only with more than one system), shown or hidden. It asks for the password, unless it is root
file=/etc/default/grub.d/zz-umbriel-edit.cfg
# What GRUB found the last time that its menu was made.
result=/var/lib/umbriel-edit/boot-menu
[ -f /etc/default/grub ] && [ -x /usr/sbin/update-grub ] || exit 0

case "${1:-}" in
    state)
        if [ -f "$file" ]; then
            echo "$(sed -n 's/^# Mode: //p' "$file") $(cat "$result" 2>/dev/null)"
        else
            . /etc/default/grub
            for more in /etc/default/grub.d/*.cfg; do [ ! -e "$more" ] || . "$more"; done
            if [ "${GRUB_TIMEOUT_STYLE:-menu}" = hidden ] || [ "${GRUB_TIMEOUT:-5}" = 0 ]; then echo "hidden hidden"; else echo "shown shown"; fi
        fi
        exit 0
        ;;
    set) case "${2:-}" in automatic | shown | hidden) ;; *) exit 2 ;; esac ;;
    *) sed -n '2,4p' "$0"; exit 2 ;;
esac

# As text, and not as this file, for root not to run what the user can change. What there was comes back if GRUB does not accept it.
# shellcheck disable=SC2016
code='set -eu
file=$1 result=$2 mode=$3
new=$(mktemp)
old=$(mktemp)
trap "rm -f \"$new\" \"$old\"" EXIT
cat > "$new" <<END
# Written by the settings of the shell of umbriel-edit. update-grub reads it, also with each new kernel.
# Mode: $mode
END
cat >> "$new" <<"END"
# Debian does not look for other systems by itself, and they would not be in the menu.
GRUB_DISABLE_OS_PROBER=false
umbriel_menu=$(sed -n "s/^# Mode: //p" /etc/default/grub.d/zz-umbriel-edit.cfg)
if [ "$umbriel_menu" = automatic ]; then
    # os-prober is what GRUB itself asks; without it there is no way to know. The others are the entries added by hand.
    umbriel_menu=shown
    if command -v os-prober >/dev/null && [ -z "$(os-prober 2>/dev/null)" ] \
        && ! grep -qsE "^[[:space:]]*(menuentry|submenu)" /etc/grub.d/4* /boot/grub/custom.cfg; then umbriel_menu=hidden; fi
fi
if [ "$umbriel_menu" = hidden ]; then
    # A second is what it takes to notice the key that opens it.
    GRUB_TIMEOUT_STYLE=hidden
    GRUB_TIMEOUT=1
else
    GRUB_TIMEOUT_STYLE=menu
    GRUB_TIMEOUT=5
fi
mkdir -p /var/lib/umbriel-edit && echo "$umbriel_menu" > /var/lib/umbriel-edit/boot-menu || true
END
had=false
[ ! -e "$file" ] || { cp "$file" "$old"; had=true; }
mkdir -p "$(dirname "$file")"
cat "$new" > "$file"
chmod 644 "$file"
if ! /usr/sbin/update-grub; then
    if $had; then cat "$old" > "$file"; else rm -f "$file"; fi
    exit 1
fi
chmod 755 /var/lib/umbriel-edit
chmod 644 "$result"'
if [ "$(id -u)" -eq 0 ]; then
    exec /bin/sh -c "$code" sh "$file" "$result" "$2"
fi
exec pkexec /bin/sh -c "$code" sh "$file" "$result" "$2"
