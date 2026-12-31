#!/bin/sh
# Shows where an application is installed, with the file manager. Takes the command that starts it.
# With --print it only says the path.
# start.sh sets this only for the shell.
unset MALLOC_CONF
if [ "$1" = --print ]; then
    print=1
    shift
fi
# What only prepares the program: "env NAME=value program".
while [ "${1##*/}" = env ] || case "$1" in *=*) true ;; *) false ;; esac; do
    shift
    while case "$1" in -*) true ;; *) false ;; esac; do
        shift
    done
done
if [ "${1##*/}" = flatpak ] && [ "$2" = run ]; then
    shift 2
    while case "$1" in -*) true ;; *) false ;; esac; do
        shift
    done
    path=$(flatpak info --show-location "$1")/files
else
    program=$(command -v -- "$1") || exit 1
    # Most of the ones in /usr/bin are links to the real place.
    path=$(readlink -f -- "$program")
fi
[ -e "$path" ] || exit 1
if [ -n "$print" ]; then
    echo "$path"
    exit
fi
# With the file selected, if the chosen file manager can do it. Another one can be answering: the first that started, or one that was
# uninstalled and is still running.
name=org.freedesktop.FileManager1
program_of() { # the first line of the input that has a command, without its folder
    sed -n 's/^Exec=//p' | head -n 1 | sed 's/^env \([A-Za-z_]*=[^ ]* \)*//; s/"//g; s/ .*//; s/.*\///' | tr '[:upper:]' '[:lower:]'
}
is_chosen() {
    entry=$(xdg-mime query default inode/directory)
    IFS=:
    for folder in ${XDG_DATA_HOME:-$HOME/.local/share} ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
        [ -n "$chosen" ] || [ -z "$entry" ] || [ ! -f "$folder/applications/$entry" ] || chosen=$(program_of < "$folder/applications/$entry")
        # Who would start to answer.
        [ -n "$answers" ] || answers=$(cat "$folder"/dbus-1/services/*.service 2>/dev/null | grep -A 3 "^Name=$name\$" | program_of)
    done
    unset IFS
    pid=$(busctl --user status "$name" 2>/dev/null | sed -n 's/^PID=//p')
    if [ -n "$pid" ]; then
        answers=$(readlink "/proc/$pid/exe" | sed 's/ (deleted)$//; s/.*\///' | tr '[:upper:]' '[:lower:]')
    fi
    [ -n "$chosen" ] && [ "$chosen" = "$answers" ]
}
uri=file://$(printf %s "$path" | python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.stdin.read()), end="")')
is_chosen && gdbus call --session --timeout 5 --dest "$name" --object-path /org/freedesktop/FileManager1 \
    --method "$name.ShowItems" "['$uri']" "" > /dev/null 2>&1 || {
    [ -d "$path" ] || path=$(dirname "$path")
    # On its own: it lasts as long as the window.
    setsid -f xdg-open "$path" > /dev/null 2>&1
}
