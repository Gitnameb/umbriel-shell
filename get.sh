#!/bin/sh
# Downloads the installer and runs it, all with one line:
#     sh -c "$(wget -qO- https://raw.githubusercontent.com/Gitnameb/umbriel-shell/main/get.sh)"
# With options for install.sh, after another "sh":  sh -c "$(wget -qO- …/get.sh)" sh --dry-run
set -eu

# Where the releases are. UMBRIEL_EDIT_URL is for another place, such as a copy to try it.
repository=Gitnameb/umbriel-shell
url=${UMBRIEL_EDIT_URL:-https://github.com/$repository/releases/latest/download}
file=umbriel-edit-debian13.tar.gz

say() { case "${LANG:-}" in es*) echo "$2" ;; *) echo "$1" ;; esac; }
fail() { say "$1" "$2" >&2; exit 1; }
download() {
    if command -v wget >/dev/null; then wget -q -O "$2" "$1"
    elif command -v curl >/dev/null; then curl -fsSL -o "$2" "$1"
    else fail "It needs wget or curl." "Hace falta wget o curl."
    fi
}

# In a function, so that nothing runs if only a part of this arrived.
main() {
    # It stays: if a part of the installation fails, it goes on from here.
    folder=${XDG_CACHE_HOME:-$HOME/.cache}/umbriel-edit/installer
    rm -rf "$folder"
    mkdir -p "$folder"
    cd "$folder"
    say "Downloading Umbriel Edit…" "Descargando Umbriel Edit…"
    { download "$url/$file" "$file" && download "$url/$file.sha256" "$file.sha256"; } \
        || fail "It could not be downloaded from $url" "No se pudo descargar de $url"
    sha256sum --check --status "$file.sha256" || fail "The download is damaged. Try again." "La descarga llegó dañada. Inténtalo otra vez."
    tar -xzf "$file"
    rm "$file" "$file.sha256"
    exec ./umbriel-edit/install.sh "$@"
}
main "$@"
