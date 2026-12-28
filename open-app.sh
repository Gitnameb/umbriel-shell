#!/bin/sh
# Opens an application under its own name: open-app.sh ID COMMAND...
# Portals save permissions, such as which screen a program records, for the name of the systemd unit where it runs. Without this,
# everything opened from the shell would be the same application. Umbriel does it with what it opens itself.
id=$1
shift
# start.sh sets this only for the shell.
unset MALLOC_CONF
if ! systemctl --user --quiet is-active umbriel-session.target 2>/dev/null; then
    exec "$@"
fi
# A dash would separate the parts of the name.
name=$(systemd-escape -- "$id")
exec systemd-run --user --scope --quiet --collect --expand-environment=no --slice=app.slice --description="$id" \
    --property=PartOf=umbriel-session.target --property=After=umbriel-session.target --property=TimeoutStopSec=5s \
    --unit="app-umbriel-$name-$$x$(date +%s).scope" -- "$@"
