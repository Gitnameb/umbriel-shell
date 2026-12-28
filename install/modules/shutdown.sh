# A program that does not close holds the shutdown for less time.
. "$(dirname "$0")/../common.sh"

step "Shutdown" "Apagado"
if grep -qs '^DefaultTimeoutStopSec' /etc/systemd/user.conf /etc/systemd/user.conf.d/*; then
    say "It already has a time of its own." "Ya tiene un tiempo propio."
else
    put /etc/systemd/user.conf.d/20-umbriel-edit.conf <<'END'
# Written by the installer of umbriel-edit. It was 90 seconds.
[Manager]
DefaultTimeoutStopSec=20s
END
fi
