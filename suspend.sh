#!/bin/sh
# Suspends the computer with the session locked, once the lock screen covers everything: otherwise the desktop would be seen on waking up.
here=$(cd "$(dirname "$0")" && pwd)
# Without a password it cannot be locked, and there is nothing to protect.
if [ "$(passwd -S 2>/dev/null | cut -d ' ' -f 2)" != NP ]; then
    work=$(mktemp -d "$XDG_RUNTIME_DIR/umbriel-suspend.XXXXXX") || exit 1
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
fi
systemctl suspend
