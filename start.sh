#!/bin/sh
# Starts the shell.
# With the defaults of its memory allocator, about 100 MB that are no longer in use never go back to the system.
# Apps.qml takes this away from the applications.
export MALLOC_CONF=narenas:2,background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0
exec qs -p "$(dirname "$(readlink -f "$0")")"
