#!/bin/sh
# Suspends the computer with the session locked. What suspends it in another way, such as closing the lid, is locked by usage-watch.py;
# from here, if it cannot be locked it does not suspend.
# suspend.sh [unattended]    unattended is when nobody asked for it: with 3, a program asks to wait (apt does it while it installs), or
#                            it needs a password, as when somebody else has a session.
ask() { busctl "$1" org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager "$2"; }
if [ "${1:-}" = unattended ]; then
    [ "$(ask call CanSuspend)" = 's "yes"' ] || exit 3
    case ":$(ask get-property BlockInhibited | cut -d '"' -f 2):" in
        *:sleep:* | *:idle:* | *:shutdown:*) exit 3 ;;
    esac
fi
"$(dirname "$0")/lock.sh" wait && systemctl suspend ${1:+--no-ask-password}
