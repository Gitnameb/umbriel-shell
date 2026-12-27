#!/bin/sh
# Locks the session with lock.qml, until the password is typed.
# lock.sh [preview]    preview only shows it, in a window that Escape closes; the password can be tried without any risk.
here=$(cd "$(dirname "$0")" && pwd)
# A change in the files of the shell must not reload it halfway.
export QS_DISABLE_FILE_WATCHER=1 QS_DISABLE_CRASH_HANDLER=1
if [ "${1:-}" = preview ]; then
    LOCK_PREVIEW=1 exec qs -p "$here/lock.qml"
fi
# Without a password there would be no way back.
if [ "$(passwd -S 2>/dev/null | cut -d ' ' -f 2)" = NP ]; then
    exec qs -p "$here" ipc call lock failed
fi
exec 9> "$XDG_RUNTIME_DIR/umbriel-edit-lock"
flock -n 9 || exit 0
# If it stops before the password, Umbriel keeps everything hidden, so it is started again.
failures=0
while [ "$failures" -lt 5 ]; do
    started=$(date +%s)
    qs -p "$here/lock.qml" 9>&-
    case $? in
        0) exit 0 ;;
        # Another program has locked it.
        3) exit 1 ;;
    esac
    [ $(($(date +%s) - started)) -ge 10 ] && failures=0
    failures=$((failures + 1))
    sleep 0.3
done
qs -p "$here" ipc call lock failed
exit 1
