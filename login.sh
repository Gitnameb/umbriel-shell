#!/bin/sh
# Shows login.qml, for greetd. If it cannot be shown, there is another login screen, of plain text, so that there is always a way in.
# login.sh [preview]    preview only shows it, in a window that Escape closes
here=$(cd "$(dirname "$0")" && pwd)
export QS_DISABLE_FILE_WATCHER=1 QS_DISABLE_CRASH_HANDLER=1
if [ "${1:-}" = preview ]; then
    LOGIN_PREVIEW=1 exec qs -p "$here/login.qml"
fi
# The copy is only there if Umbriel is not installed for everybody.
umbriel="$here/umbriel"
[ -x "$umbriel" ] || umbriel=/usr/local/bin/umbriel
if [ "${1:-}" = inside ]; then
    qs -p "$here/login.qml" && touch "$LOGIN_DONE"
    exec "$umbriel" msg session-quit skip-confirmation
fi

plain() {
    # What it starts if no other session is chosen with F3: ours, or the first there is.
    start=/usr/local/bin/start-umbriel
    [ -x "$start" ] || start=$(cat /usr/local/share/wayland-sessions/*.desktop /usr/share/wayland-sessions/*.desktop 2>/dev/null | sed -n 's/^Exec=//p' | head -n 1)
    exec tuigreet --time --remember --asterisks --sessions /usr/local/share/wayland-sessions:/usr/share/wayland-sessions --cmd "${start:-/bin/sh}"
}
[ -x "$umbriel" ] && command -v qs >/dev/null || plain
if [ -r /etc/default/locale ]; then
    . /etc/default/locale
    export LANG LC_ALL LC_MESSAGES LC_TIME
    for name in LC_ALL LC_MESSAGES LC_TIME; do eval "[ -n \"\$$name\" ]" || unset $name; done
fi
XKBMODEL='' XKBLAYOUT='' XKBVARIANT='' XKBOPTIONS=''
[ ! -r /etc/default/keyboard ] || . /etc/default/keyboard

work=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/umbriel-login.XXXXXX") || plain
export LOGIN_READY="$work/ready" LOGIN_DONE="$work/done"
mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/umbriel-edit"
cat > "$work/config.toml" <<END
[general]
show_cheatsheet = false
xwayland = false
[input.keyboard]
layout = "${XKBLAYOUT:-us}"
variant = "$XKBVARIANT"
model = "$XKBMODEL"
options = "$XKBOPTIONS"
END

for attempt in 1 2; do
    rm -f "$LOGIN_READY"
    systemd-cat -t umbriel-login "$umbriel" -c "$work/config.toml" -s "sh '$here/login.sh' inside" &
    running=$!
    # Nothing to see after a while: it is stuck, and it would be again.
    (
        sleep 12
        [ -e "$LOGIN_READY" ] || { touch "$work/stuck"; kill -KILL "$running"; }
    ) &
    guard=$!
    wait "$running"
    kill "$guard" 2>/dev/null
    if [ -e "$LOGIN_DONE" ]; then
        rm -rf "$work"
        exit 0
    fi
    [ ! -e "$work/stuck" ] || break
done
rm -rf "$work"
plain
