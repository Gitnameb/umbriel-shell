#!/bin/sh
# Installs this shell and its edit of Umbriel on Debian 13 or testing, also on one just installed without any desktop.
# Run it again with newer files to update. See install/README.md.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
. "$here/install/common.sh"

usage() {
    say "Usage: ./install.sh [OPTIONS]
  --dry-run         only tell what it would do, without changing anything
  --only A,B        only these parts
  --skip A,B        all but these parts
  --prebuilt        Umbriel already compiled, without asking
  --build           compile Umbriel, without asking
  --packages WHICH  debian: those of Debian, the most tested. By default, the last ones chosen, or these
                    release: the last ones that their developers published, made
                    here. They may take some days to arrive
                    git-dev: the code of today, still to be published; it may fail
                    The version of Debian does not change with any of them
  --families WHICH  on: what comes from the backports goes on coming from there,
                    for apt not to refuse to install other programs. By default
                    off: apt as it comes in Debian
  --yes             do not ask before starting
  --replace-login   use the login screen of this shell even if there is another one
  --umbriel FOLDER  source code of Umbriel (by default, the \"umbriel\" folder next to this one, or else it is downloaded)
Parts:" \
        "Uso: ./install.sh [OPCIONES]
  --dry-run          solo decir qué haría, sin cambiar nada
  --only A,B         solo estas partes
  --skip A,B         todas menos estas partes
  --prebuilt         Umbriel ya compilado, sin preguntar
  --build            compilar Umbriel, sin preguntar
  --packages CUÁLES  debian: los de Debian, los más probados. Por defecto, los últimos elegidos, o estos
                     release: los últimos que publicaron sus desarrolladores,
                     hechos aquí. Pueden tardar unos días en llegar
                     git-dev: el código de hoy, aún sin publicar; puede fallar
                     Ninguna cambia la versión de Debian
  --families CUÁL    on: lo que viene de los backports sigue viniendo de ahí, para
                     que apt no se niegue a instalar otros programas. Por defecto
                     off: apt como viene en Debian
  --yes              no preguntar antes de empezar
  --replace-login    usar la pantalla de inicio de esta shell aunque haya otra
  --umbriel CARPETA  código de Umbriel (por defecto, la carpeta \"umbriel\" junto a esta; si no está, se descarga)
Partes:"
    for module in $MODULES; do printf '  %-10s %s\n' "$module" "$(about "$module")"; done
}
# The parts of a list with commas, checked.
parts() {
    for module in $(echo "$1" | tr , ' '); do
        about "$module" >/dev/null || fail "There is no part \"$module\". See ./install.sh --help" "No existe la parte «$module». Mira ./install.sh --help"
        printf '%s ' "$module"
    done
}

ask=true
dry=
replace_login=
how=
# The ones chosen the last time.
packages_from=$(cat /usr/local/share/umbriel-edit/packages-from 2>/dev/null || echo debian)
# As they were called at first.
case "$packages_from" in new) packages_from=release ;; dev) packages_from=git-dev ;; esac
families=$(cat /usr/local/share/umbriel-edit/families 2>/dev/null || echo on)
only=$MODULES
skip=
umbriel="$here/../umbriel"
is_given=
while [ $# -gt 0 ]; do
    case "$1" in
        --yes) ask=false ;;
        --dry-run) dry=1 ;;
        --replace-login) replace_login=1 ;;
        --prebuilt | --build) how=${1#--} ;;
        --only | --skip | --umbriel | --packages | --families)
            [ $# -ge 2 ] || { usage; exit 2; }
            case "$1" in
                --only) only=$(parts "$2") ;;
                --skip) skip=$(parts "$2") ;;
                --umbriel) umbriel=$2 is_given=1 ;;
                --families)
                    case "$2" in on | off) families=$2 ;; *) usage; exit 2 ;; esac
                    ;;
                --packages)
                    case "$2" in debian | release | git-dev) packages_from=$2 ;; *) usage; exit 2 ;; esac
                    ;;
            esac
            shift
            ;;
        -h | --help) usage; exit 0 ;;
        *) usage; exit 2 ;;
    esac
    shift
done
# In their order, whatever the one they were given in.
chosen=
system=
later=
for module in $MODULES; do
    if has "$only" "$module" && ! has "$skip" "$module"; then
        chosen="$chosen $module"
        if has "$USER_MODULES" "$module"; then later="${later:+$later,}$module"; else system="$system $module"; fi
    fi
done
[ -n "$chosen" ] || fail "No part is left to install." "No queda ninguna parte por instalar."

[ "$(id -u)" -ne 0 ] || fail "Run it as your user, not as root: it asks for the password when needed." \
    "Ejecútalo con tu usuario, no como root: pide la contraseña cuando hace falta."
. /etc/os-release
if is_testing; then
    say "This is Debian testing: it has newer programs, but it changes almost every day and something may stop working after an update." \
        "Esto es Debian testing: trae programas más nuevos, pero cambia casi cada día y algo puede dejar de funcionar tras una actualización."
elif [ "$release" != trixie ]; then
    fail "This installer is for Debian 13 and testing (this is ${PRETTY_NAME:-unknown})." \
        "Este instalador es para Debian 13 y testing (esto es ${PRETTY_NAME:-desconocido})."
fi
case "$(dpkg --print-architecture)" in
    amd64 | arm64) ;;
    *) fail "Only for 64-bit PCs and ARM (amd64, arm64)." "Solo para PC y ARM de 64 bits (amd64, arm64)." ;;
esac
# The package, if there is one for this kind of computer.
package=
# It is compiled with the libraries of Debian 13, and testing has others.
is_testing || for file in "$here"/../umbriel-edit_*_"$(dpkg --print-architecture)".deb; do
    [ ! -f "$file" ] || package=$(cd "$(dirname "$file")" && pwd)/${file##*/}
done
# Not the original one either, that somebody may have there.
is_edit() { [ -f "$1/meson.build" ] && grep -q mod_held "$1"/src/config/*.cpp 2>/dev/null; }
downloads=
if [ -z "$package$is_given" ] && [ -n "$umbriel_repository" ] && ! is_edit "$umbriel"; then
    downloads=1
    is_testing || [ "$(dpkg --print-architecture)" != amd64 ] || package=$umbriel_repository/releases/latest/download/$umbriel_package
fi
if has "$chosen" umbriel; then
    if [ -z "$package" ]; then
        [ "$how" != prebuilt ] || fail "There is no compiled Umbriel for this computer next to this folder. Use --build." \
            "No hay un Umbriel compilado para este equipo junto a esta carpeta. Usa --build."
        [ "$how" = build ] || say "There is no compiled Umbriel for this computer: it will be compiled." \
            "No hay un Umbriel compilado para este equipo: se compilará."
        how=build
    elif [ -z "$how" ]; then
        how=prebuilt
        if $ask && [ -z "$dry" ]; then
            say "How do you want to install Umbriel?
  1) Already compiled: some seconds (recommended)
  2) Compile it here: some minutes and 600 MB of tools" "¿Cómo quieres instalar Umbriel?
  1) Ya compilado: unos segundos (recomendado)
  2) Compilarlo aquí: unos minutos y 600 MB de herramientas"
            printf '[1] '
            read -r answer
            case "$answer" in "" | 1) ;; 2) how=build ;; *) fail "Choose 1 or 2." "Elige 1 o 2." ;; esac
            echo
        fi
    fi
fi
if [ "$how" = prebuilt ]; then
    umbriel=$package
elif [ -n "$downloads" ]; then
    umbriel=$umbriel_repository
elif has "$chosen" umbriel; then
    [ -f "$umbriel/meson.build" ] || fail "The source code of Umbriel is not in $umbriel. Use --umbriel FOLDER." \
        "El código de Umbriel no está en $umbriel. Usa --umbriel CARPETA."
    umbriel=$(cd "$umbriel" && pwd)
    is_edit "$umbriel" \
        || fail "$umbriel is not the edit of Umbriel that this shell needs." "$umbriel no es el edit de Umbriel que necesita esta shell."
fi
if has "$chosen" packages || has "$chosen" umbriel; then
    space=2
    [ "$how" != build ] || space=4
    [ "$packages_from" = debian ] || space=6
    [ "$(df --output=avail -k "$HOME" | tail -n 1)" -gt 1000000 ] && [ "$(df --output=avail -k /usr | tail -n 1)" -gt ${space}000000 ] \
        || fail "$space GB of free space are needed." "Hacen falta $space GB libres."
fi

say "This will do:" "Esto va a hacer:"
for module in $chosen; do printf '  %-10s %s\n' "$module" "$(about "$module")"; done
if has "$chosen" hardware; then
    echo
    if command -v python3 >/dev/null; then
        say "Hardware found, and what it needs:" "Hardware encontrado, y lo que necesita:"
        python3 -I "$here/install/modules/hardware.py"
    else
        say "The hardware is looked at after the packages, as it needs python3." "El hardware se mira después de los paquetes, porque necesita python3."
    fi
fi
echo
if [ -n "$dry" ]; then
    say "This is a rehearsal: nothing changes." "Es un ensayo: no cambia nada."
else
    say "What it replaces is kept in a copy." "De lo que sustituya queda una copia."
    if $ask; then
        say "Continue? [y/N]" "¿Continuar? [s/N]"
        read -r answer
        case "$answer" in [yYsS]*) ;; *) exit 0 ;; esac
    fi
fi

if [ -n "$system" ]; then
    # shellcheck disable=SC2086 # One word per module.
    set -- /bin/sh "$here/install/system.sh" "$umbriel" "$(id -un)" "${LANG:-C}" "${dry:--}" "${later:--}" "${replace_login:--}" "$packages_from" "$families" $system
    if [ -n "$dry" ]; then "$@"; else as_root "$@"; fi
fi
if has "$chosen" login && [ -z "$dry" ]; then
    # For the first start to have the wallpaper already, if the shell is in use.
    qs -p "$here" ipc call loginLook save >/dev/null 2>&1 || true
fi
for module in $(echo "$later" | tr , ' '); do
    DRY=$dry sh -eu "$here/install/modules/$module.sh"
done
[ -z "$dry" ] || exit 0

[ -e /dev/dri/card0 ] || [ -e /dev/dri/card1 ] || say "Warning: there is no graphics driver working. An NVIDIA or a very new card may need its own." \
    "Aviso: no hay ningún controlador gráfico funcionando. Una NVIDIA o una tarjeta muy nueva puede necesitar el suyo."
step "Ready. Restart the computer and log in." "Listo. Reinicia el equipo e inicia sesión."
say "Tap Super to open the launcher; hold it to see the window buttons. Super+Enter opens a terminal." \
    "Toca Super para abrir el cajón de apps; mantenlo para ver los botones de ventana. Super+Intro abre una terminal."
