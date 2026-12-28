#!/bin/sh
# Compiles Umbriel into a package of Debian, for the computers where it is not going to be compiled.
# make-deb.sh UMBRIEL_FOLDER VERSION [OUTPUT_FOLDER]     VERSION is the one that make-bundle.sh tells.
# Do it on a clean Debian 13, with what modules/umbriel.sh installs to compile and dpkg-dev: the package asks for the versions of the
# libraries that this computer has. It goes to /usr/local and is not called "umbriel", so that the official package can be installed too.
set -eu
usage="Usage: make-deb.sh UMBRIEL_FOLDER VERSION [OUTPUT_FOLDER]"
umbriel=$(cd "${1:?"$usage"}" && pwd)
version=${2:?"$usage"}
output=$(cd "${3:-.}" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"
name=umbriel-edit
architecture=$(dpkg --print-architecture)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
root="$work/root"

meson setup "$work/build" "$umbriel" $UMBRIEL_OPTIONS
nice meson compile -C "$work/build"
DESTDIR="$root" meson install -C "$work/build" --no-rebuild --quiet --strip
name_session "$root/usr/local/share/wayland-sessions/umbriel.desktop"
install -D -m 644 "$umbriel/LICENSE" "$root/usr/share/doc/$name/copyright"

# dpkg-shlibdeps finds out the libraries and wants the control file of a source package.
mkdir -p "$work/debian" "$root/DEBIAN"
printf 'Source: %s\n\nPackage: %s\nArchitecture: any\n' "$name" "$name" > "$work/debian/control"
libraries=$(cd "$work" && dpkg-shlibdeps -O "$root/usr/local/bin/umbriel" | sed 's/^shlibs:Depends=//')
[ -n "$libraries" ]
cat > "$root/DEBIAN/control" <<END
Package: $name
Version: $version
Architecture: $architecture
Maintainer: Umbriel Edit <umbriel-edit@localhost>
Installed-Size: $(du -sk --exclude=DEBIAN "$root" | cut -f1)
Depends: $libraries
Recommends: xwayland, xdg-desktop-portal-umbriel
Section: x11
Priority: optional
Homepage: https://github.com/noctalia-dev/umbriel
Description: personal edit of the Umbriel Wayland compositor
 Umbriel with some changes to go with its own shell. It is not the official
 one, nor pretends to be better: that is the package "umbriel".
END
(cd "$root" && find usr -type f -exec md5sum {} + > DEBIAN/md5sums)
chmod -R u+rwX,go+rX,go-w "$root"
dpkg-deb --root-owner-group -Zxz --build "$root" "$output/${name}_${version}_$architecture.deb"
