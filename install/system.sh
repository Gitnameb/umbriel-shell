#!/bin/sh
# Runs the modules that need root, for install.sh: system.sh UMBRIEL_FOLDER USER LANG DRY LATER MODULE...
# LATER are the modules that go after these, for the message if one fails; "-" for none.
set -eu
export umbriel="$1" user="$2" LANG="$3" DRY="${4#-}"
later=${5#-}
shift 5
# "su" keeps the path of the user, without these.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export DEBIAN_FRONTEND=noninteractive
# For uninstall.sh.
export state=/usr/local/share/umbriel-edit
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"
umask 022
run mkdir -p "$state"

while [ $# -gt 0 ]; do
    if ! sh -eu "$here/modules/$1.sh"; then
        left=$(echo "$@" | tr ' ' ,)
        say "The part \"$1\" failed; the previous ones are done. Once it is solved, go on with:  ./install.sh --only $left${later:+,$later}" \
            "Falló la parte «$1»; las anteriores ya están. Cuando esté resuelto, sigue con:  ./install.sh --only $left${later:+,$later}" >&2
        exit 1
    fi
    shift
done
