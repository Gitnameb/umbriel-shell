#!/bin/sh
# Packs the shell and the source code of Umbriel in one file, to install them on another computer.
# make-bundle.sh UMBRIEL_REPOSITORY [OUTPUT_FILE [PACKAGE]]     PACKAGE is what make-deb.sh makes; without it, it can only be compiled
# make-bundle.sh --version UMBRIEL_REPOSITORY                   the version for make-deb.sh
# Takes the last commit of both, without changes still to be committed.
set -eu
shell=$(cd "$(dirname "$0")/.." && pwd)
# It grows with each commit, for apt to know which one is newer.
version_of() { echo "$(git -C "$1" show HEAD:VERSION)+edit$(git -C "$1" rev-list --count HEAD).g$(git -C "$1" rev-parse --short=8 HEAD)"; }
if [ "${1:-}" = --version ]; then
    version_of "${2:?}"
    exit 0
fi
umbriel=${1:?"Usage: make-bundle.sh UMBRIEL_REPOSITORY [OUTPUT_FILE [PACKAGE]]"}
output=${2:-umbriel-edit-debian13.tar.gz}
package=${3:-}
if [ -n "$package" ] && [ "$(dpkg-deb -f "$package" Version)" != "$(version_of "$umbriel")" ]; then
    echo "$package is not of the last commit of Umbriel, $(version_of "$umbriel")" >&2
    exit 1
fi
folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
mkdir -p "$folder/umbriel-edit/shell" "$folder/umbriel-edit/umbriel"
git -C "$shell" archive HEAD | tar -x -C "$folder/umbriel-edit/shell"
git -C "$umbriel" archive HEAD | tar -x -C "$folder/umbriel-edit/umbriel"
[ -z "$package" ] || cp "$package" "$folder/umbriel-edit/"
cat > "$folder/umbriel-edit/install.sh" <<'END'
#!/bin/sh
exec "$(dirname "$0")/shell/install.sh" "$@"
END
chmod +x "$folder/umbriel-edit/install.sh"
tar -czf "$output" -C "$folder" --owner=0 --group=0 umbriel-edit
# get.sh checks it.
(cd "$(dirname "$output")" && sha256sum "$(basename "$output")" > "$(basename "$output").sha256")
echo "$output"
