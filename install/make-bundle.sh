#!/bin/sh
# Packs the shell and the source code of Umbriel in one file, to install them on another computer.
# make-bundle.sh UMBRIEL_REPOSITORY [OUTPUT_FILE]
# Takes the last commit of both, without changes still to be committed.
set -eu
shell=$(cd "$(dirname "$0")/.." && pwd)
umbriel=${1:?"Usage: make-bundle.sh UMBRIEL_REPOSITORY [OUTPUT_FILE]"}
output=${2:-umbriel-edit-debian13.tar.gz}
folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
mkdir -p "$folder/umbriel-edit/shell" "$folder/umbriel-edit/umbriel"
git -C "$shell" archive HEAD | tar -x -C "$folder/umbriel-edit/shell"
git -C "$umbriel" archive HEAD | tar -x -C "$folder/umbriel-edit/umbriel"
cat > "$folder/umbriel-edit/install.sh" <<'END'
#!/bin/sh
exec "$(dirname "$0")/shell/install.sh" "$@"
END
chmod +x "$folder/umbriel-edit/install.sh"
tar -czf "$output" -C "$folder" --owner=0 --group=0 umbriel-edit
echo "$output"
