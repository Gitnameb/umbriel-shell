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
# With the file selected, if the file manager can do it.
uri=file://$(printf %s "$path" | python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.stdin.read()), end="")')
gdbus call --session --timeout 5 --dest org.freedesktop.FileManager1 --object-path /org/freedesktop/FileManager1 \
    --method org.freedesktop.FileManager1.ShowItems "['$uri']" "" > /dev/null 2>&1 || {
    [ -d "$path" ] || path=$(dirname "$path")
    exec xdg-open "$path"
}
