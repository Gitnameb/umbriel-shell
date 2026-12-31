#!/bin/sh
# Starts the shell.
# With the defaults of its memory allocator, about 100 MB that are no longer in use never go back to the system.
# Apps.qml takes this away from the applications.
export MALLOC_CONF=narenas:2,background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0
# The portal tells the applications whether the theme is dark. When a session closes, D-Bus can try to start it without a screen, and then
# whoever opens another session within 2 minutes waits for that attempt. Starting it here, by its service, ends the wait.
systemctl --user start --no-block xdg-desktop-portal-gtk.service xdg-desktop-portal-umbriel.service xdg-desktop-portal.service 2>/dev/null
exec qs -p "$(dirname "$(readlink -f "$0")")"
