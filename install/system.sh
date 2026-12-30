#!/bin/sh
# Runs the modules that need root, for install.sh: system.sh UMBRIEL USER LANG DRY LATER REPLACE_LOGIN PACKAGES_FROM FAMILIES MODULE...
# UMBRIEL is the folder of its source code, or its package.
# LATER are the modules that go after these, for the message if one fails; "-" for none.
# REPLACE_LOGIN is 1 to use our login screen even if there is another one, or "-".
set -eu
export umbriel="$1" user="$2" LANG="$3" DRY="${4#-}"
later=${5#-}
export replace_login="${6#-}" packages_from="$7" families="$8"
shift 8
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
        # The same choice as now, but if it is the package that failed.
        case "$umbriel" in *.deb) how=--prebuilt; [ "$1" != umbriel ] || how=--build ;; *) how=--build ;; esac
        left=$(echo "$@" | tr ' ' ,)
        say "The part \"$1\" failed; the previous ones are done. Once it is solved, go on with:  ./install.sh $how --packages $packages_from --families $families --only $left${later:+,$later}" \
            "Falló la parte «$1»; las anteriores ya están. Cuando esté resuelto, sigue con:  ./install.sh $how --packages $packages_from --families $families --only $left${later:+,$later}" >&2
        exit 1
    fi
    shift
done
