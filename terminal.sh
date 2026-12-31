#!/bin/sh
# Opens the terminal chosen in the settings, with a command inside if there is one: terminal.sh [COMMAND...]
# The choice is the first line of xdg-terminals.list, which other programs read too. Without it, or if it is not installed any more, foot,
# or any other one.
folders="${XDG_DATA_HOME:-$HOME/.local/share} $(echo "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr : ' ')"
# In the first group: the others are its actions.
value() {
    sed -n "/^\[Desktop Entry\]/,/^\[Desktop Action/s/^$1=//p" "$file" | head -n 1
}
found() {
    for folder in $folders; do
        file=$folder/applications/$1
        [ -f "$file" ] || continue
        line=$(value Exec | sed 's/ *%[a-zA-Z]//g')
        [ -n "$line" ] && command -v "$(value TryExec | grep . || echo "${line%% *}")" >/dev/null && return
    done
    return 1
}
chosen=$(grep -sm 1 '^[^#].*\.desktop$' "${XDG_CONFIG_HOME:-$HOME/.config}/xdg-terminals.list")
if ! { [ -n "$chosen" ] && found "$chosen"; } && ! found foot.desktop; then
    # shellcheck disable=SC2086
    any=$(for folder in $folders; do grep -ls '^Categories=.*TerminalEmulator' "$folder"/applications/*.desktop; done | head -n 1)
    [ -n "$any" ] && found "${any##*/}" || exit 127
fi
if [ $# -gt 0 ]; then
    # What goes before the command. Almost all of them take -e.
    before=$(value X-TerminalArgExec)
    case "$line" in *gnome-terminal* | *ptyxis* | *kgx*) before=${before:---} ;; esac
    set -- "${before:--e}" "$@"
fi
eval "exec $line \"\$@\""
