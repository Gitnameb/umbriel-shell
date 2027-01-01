# Shared by the scripts of this folder.

# say "English" "Spanish"
say() {
    case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
        es*) printf '%s\n' "$2" ;;
        *) printf '%s\n' "$1" ;;
    esac
}
step() { printf '\n\033[1m'; say "$1" "$2"; printf '\033[0m'; }
fail() { printf '\033[31m' >&2; say "$1" "$2" >&2; printf '\033[0m' >&2; exit 1; }

# progress LOG: a line that tells how something that writes in LOG is going, until it is killed. Ninja writes there [done/total].
progress() {
    begin=$(date +%s)
    built=
    while kill -0 $$ 2>/dev/null; do
        # Those of a few steps are not the compilation.
        count=$(tail -c 200000 "$1" 2>/dev/null | tr '\r' '\n' | sed -n 's/^\[\([0-9]*\)\/\([0-9][0-9][0-9]*\)\] .*/\1 \2/p' | tail -n 1)
        spent=$(($(date +%s) - begin))
        spent=$(printf '%d:%02d' $((spent / 60)) $((spent % 60)))
        if [ -n "$count" ] && [ "${count% *}" -lt "${count#* }" ]; then
            built=1
            count="${count% *}/${count#* } ($((${count% *} * 100 / ${count#* })) %)"
            line=$(say "Compiling: $count" "Compilando: $count")
        elif [ -n "$built" ]; then
            line=$(say "Making the package" "Haciendo el paquete")
        else
            line=$(say "Downloading and preparing" "Descargando y preparando")
        fi
        printf '\r\033[K  %s · %s' "$line" "$spent"
        sleep 1
    done
}

# Asks for the password once, with sudo or, where there is none, with the one of root.
as_root() {
    if command -v sudo >/dev/null && id -nG | tr ' ' '\n' | grep -qx sudo; then
        sudo -- "$@"
    else
        say "The password of root (the administrator) is needed." "Hace falta la contraseña de root (el administrador)."
        # The arguments reach the command as they are, whatever they contain.
        su root -s /bin/sh -c 'exec "$0" "$@"' -- "$@"
    fi
}

# trixie is Debian 13.
release=$(. /etc/os-release && [ "${ID:-}" = debian ] && echo "${VERSION_CODENAME:-}") || release=
# Testing and unstable have the name of the next Debian and "/sid" there, whatever it is. One already published has its number.
is_testing() { [ -n "$release" ] && grep -qs '/sid$' /etc/debian_version; }

# Every part of the installer, in order. Each one is a file in modules/ and can be run on its own: ./install.sh --only NAME
MODULES="families packages versions hardware umbriel login network shutdown startup shell"
# The only one that does not need root.
USER_MODULES="shell"
about() {
    case "$1" in
        families) say "apt keeps together the programs of the backports (--families)" "apt mantiene juntos los programas de los backports (--families)" ;;
        packages) say "repositories and packages of the desktop, about 1 GB" "repositorios y paquetes del escritorio, unos 1 GB" ;;
        versions) say "Quickshell and WirePlumber: those of Debian, or newer ones (--packages)" "Quickshell y WirePlumber: los de Debian, o más nuevos (--packages)" ;;
        hardware) say "what the hardware of this computer needs: firmware and video" "lo que necesita el hardware de este equipo: firmware y vídeo" ;;
        umbriel) say "Umbriel in /usr/local, already compiled or compiling it here" "Umbriel en /usr/local, ya compilado o compilándolo aquí" ;;
        login) say "login screen on starting, if there is none" "pantalla de inicio de sesión al arrancar, si no hay ninguna" ;;
        network) say "let NetworkManager handle the network, for the shell to be able to" "dejar la red a NetworkManager, para que la shell pueda manejarla" ;;
        shutdown) say "wait 20 seconds and not 90 for a program that does not close" "esperar 20 segundos y no 90 a un programa que no se cierra" ;;
        startup) say "hide the menu of GRUB while there is only one system" "ocultar el menú de GRUB mientras solo haya un sistema" ;;
        shell) say "the shell in ~/shell and its configuration in ~/.config" "la shell en ~/shell y su configuración en ~/.config" ;;
        *) return 1 ;;
    esac
}
# apt_new PACKAGE...: those that Debian 13 has too old, or does not have. Testing already has them new, and must not take them from the 13.
apt_new() { if is_testing; then apt_install "$@"; else apt_install -t trixie-backports "$@"; fi; }
# Where the edit of Umbriel is published, for when it is not next to the shell, as on cloning only this repository. The releases there have
# the package with this name.
umbriel_repository=${UMBRIEL_REPOSITORY:-https://github.com/Gitnameb/umbriel}
umbriel_branch=${UMBRIEL_BRANCH:-edit}
umbriel_package=umbriel-edit_debian13_amd64.deb
# How it is compiled, here and in the package.
UMBRIEL_OPTIONS="--buildtype=release --prefix=/usr/local -Dtests=disabled -Dharness=disabled -Dinit=systemd"
name_session() { sed -i 's/^Name=.*/Name=Umbriel Edit/; s/^Comment=.*/Comment=A personal edit of Umbriel, with its own shell/' "$1"; }
has() { case " $1 " in *" $2 "*) true ;; *) false ;; esac; }

# With --dry-run (DRY=1) these only tell what they would do. Modules change nothing without them.
run() {
    if [ -n "${DRY:-}" ]; then printf '  + %s\n' "$*"; else "$@"; fi
}
# put FILE [MODE]: writes what comes through the input.
put() {
    if [ -n "${DRY:-}" ]; then
        printf '  > %s\n' "$1"
        cat >/dev/null
    else
        mkdir -p "$(dirname "$1")"
        cat > "$1.new"
        chmod "${2:-644}" "$1.new"
        mv "$1.new" "$1"
    fi
}
apt_install() {
    run apt-get install -y --no-install-recommends "$@" \
        || fail "The packages could not be installed." "No se pudieron instalar los paquetes."
}
