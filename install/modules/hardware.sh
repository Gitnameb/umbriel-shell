# What the hardware of this computer needs. hardware.py finds it out.
. "$(dirname "$0")/../common.sh"

step "Hardware of this computer" "Hardware de este equipo"
if ! command -v python3 >/dev/null; then
    if [ -n "${DRY:-}" ]; then
        say "It cannot be looked at yet: it needs python3, which comes with the packages." \
            "Todavía no se puede mirar: necesita python3, que viene con los paquetes."
        exit 0
    fi
    apt_install python3
fi
packages=$(python3 -I "$(dirname "$0")/hardware.py" --packages)
# Firmware is in a part of Debian that not everybody has enabled.
case "$packages" in
    *firmware-* | *microcode*)
        if ! apt-cache policy | grep -q 'c=non-free-firmware'; then
            put /etc/apt/sources.list.d/debian-firmware.sources <<END
Types: deb
URIs: http://deb.debian.org/debian
Suites: $release
Components: non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
END
            run apt-get update
        fi
        ;;
esac
# One that this Debian does not have must not stop the rest.
found=
for package in $packages; do
    if [ -n "${DRY:-}" ] || apt-cache show "$package" >/dev/null 2>&1; then
        found="$found $package"
    else
        say "  ! $package is not in the repositories: it is left out." "  ! $package no está en los repositorios: se queda fuera."
    fi
done
# shellcheck disable=SC2086 # One word per package.
[ -z "$found" ] || apt_install $found
