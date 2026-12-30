#!/bin/sh
# Locks the session with lock.qml, until the password is typed.
# lock.sh [preview|wait]    preview only shows it, in a window that Escape closes; the password can be tried without any risk.
#                           wait ends as soon as the lock screen covers everything, before the password; with 1, it could not lock.
here=$(cd "$(dirname "$0")" && pwd)
# A change in the files of the shell must not reload it halfway.
export QS_DISABLE_FILE_WATCHER=1 QS_DISABLE_CRASH_HANDLER=1
if [ "${1:-}" = preview ]; then
    LOCK_PREVIEW=1 exec qs -p "$here/lock.qml"
fi
has_password() { [ "$(passwd -S 2>/dev/null | cut -d ' ' -f 2)" != NP ]; }
if [ "${1:-}" = wait ]; then
    # Without a password it cannot be locked, and there is nothing to protect.
    has_password || exit 0
    work=$(mktemp -d "$XDG_RUNTIME_DIR/umbriel-lock.XXXXXX") || exit 1
    trap 'rm -rf "$work"' EXIT
    # It goes on after this ends. Its result is only written if it ends: with 0, it was already locked.
    LOCK_READY="$work/ready" setsid sh -c '"$1/lock.sh"; echo $? > "$2/result"' sh "$here" "$work" >/dev/null 2>&1 &
    tries=0
    while [ ! -e "$work/ready" ] && [ "$(cat "$work/result" 2>/dev/null)" != 0 ]; do
        # lock.sh already tells when it cannot lock.
        [ "$tries" -lt 100 ] && [ ! -s "$work/result" ] || exit 1
        tries=$((tries + 1))
        sleep 0.1
    done
    exit 0
fi
# Without a password there would be no way back.
if ! has_password; then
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
