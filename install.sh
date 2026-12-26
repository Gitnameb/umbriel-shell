#!/bin/sh
# Installs this shell and its edit of Umbriel on Debian 13, also on one just installed without any desktop.
# Run it again with newer files to update. See install/README.md.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
. "$here/install/common.sh"

usage() {
    say "Usage: ./install.sh [--yes] [--umbriel FOLDER]
  --yes             do not ask before starting
  --umbriel FOLDER  source code of Umbriel (by default, the \"umbriel\" folder next to this one)" \
        "Uso: ./install.sh [--yes] [--umbriel CARPETA]
  --yes              no preguntar antes de empezar
  --umbriel CARPETA  código de Umbriel (por defecto, la carpeta \"umbriel\" junto a esta)"
}

ask=true
umbriel="$here/../umbriel"
while [ $# -gt 0 ]; do
    case "$1" in
        --yes) ask=false ;;
        --umbriel) [ $# -ge 2 ] || { usage; exit 2; }; umbriel=$2; shift ;;
        -h | --help) usage; exit 0 ;;
        *) usage; exit 2 ;;
    esac
    shift
done

[ "$(id -u)" -ne 0 ] || fail "Run it as your user, not as root: it asks for the password when needed." \
    "Ejecútalo con tu usuario, no como root: pide la contraseña cuando hace falta."
. /etc/os-release
[ "${ID:-}" = debian ] && [ "${VERSION_ID:-}" = 13 ] || fail "This installer is for Debian 13 (this is ${PRETTY_NAME:-unknown})." \
    "Este instalador es para Debian 13 (esto es ${PRETTY_NAME:-desconocido})."
case "$(dpkg --print-architecture)" in
    amd64 | arm64) ;;
    *) fail "Only for 64-bit PCs and ARM (amd64, arm64)." "Solo para PC y ARM de 64 bits (amd64, arm64)." ;;
esac
[ -f "$umbriel/meson.build" ] || fail "The source code of Umbriel is not in $umbriel. Use --umbriel FOLDER." \
    "El código de Umbriel no está en $umbriel. Usa --umbriel CARPETA."
umbriel=$(cd "$umbriel" && pwd)
grep -q mod_held "$umbriel"/src/config/*.cpp 2>/dev/null \
    || fail "$umbriel is not the edit of Umbriel that this shell needs." "$umbriel no es el edit de Umbriel que necesita esta shell."
[ "$(df --output=avail -k "$HOME" | tail -n 1)" -gt 1000000 ] && [ "$(df --output=avail -k /usr | tail -n 1)" -gt 4000000 ] \
    || fail "4 GB of free space are needed." "Hacen falta 4 GB libres."

say "This will:
  - add the backports of Debian and the repository of Noctalia (libraries of Umbriel)
  - install the packages of the desktop, about 2 GB
  - compile and install Umbriel in /usr/local
  - put the shell in ~/shell and its configuration in ~/.config/umbriel
  - show a login screen on starting, if there is none
  - let NetworkManager handle the network, for the shell to be able to
What it replaces is kept in a copy." \
    "Esto va a:
  - añadir los backports de Debian y el repositorio de Noctalia (bibliotecas de Umbriel)
  - instalar los paquetes del escritorio, unos 2 GB
  - compilar e instalar Umbriel en /usr/local
  - poner la shell en ~/shell y su configuración en ~/.config/umbriel
  - mostrar una pantalla de inicio de sesión al arrancar, si no hay ninguna
  - dejar la red a NetworkManager, para que la shell pueda manejarla
De lo que sustituya queda una copia."
if $ask; then
    say "Continue? [y/N]" "¿Continuar? [s/N]"
    read -r answer
    case "$answer" in [yYsS]*) ;; *) exit 0 ;; esac
fi

as_root /bin/sh "$here/install/system.sh" "$umbriel" "$(id -un)" "${LANG:-C}"

step "Installing the shell" "Instalando la shell"
now=$(date +%Y%m%d-%H%M%S)
config="${XDG_CONFIG_HOME:-$HOME/.config}"
if [ "$here" = "$(readlink -f "$HOME/shell")" ]; then
    : # It is already in its place.
elif [ -e "$HOME/shell/.git" ]; then
    say "~/shell is a git repository: it stays as it is. Update it with git." "~/shell es un repositorio de git: se queda como está. Actualízalo con git."
else
    # Complete before it takes the place of the previous one.
    new=$(mktemp -d "$HOME/.shell-new.XXXXXX")
    cp -a "$here/." "$new"
    chmod 755 "$new"
    if [ -e "$HOME/shell" ] || [ -L "$HOME/shell" ]; then
        if diff -r "$HOME/shell" "$new" >/dev/null 2>&1; then
            rm -rf "$HOME/shell"
        else
            mv "$HOME/shell" "$HOME/shell.before-$now"
            say "The previous one is in ~/shell.before-$now" "La anterior está en ~/shell.before-$now"
        fi
    fi
    mv "$new" "$HOME/shell"
fi

mkdir -p "$config/umbriel" "$config/xdg-desktop-portal-umbriel"
if ! grep -qs 'shell/config/umbriel.toml' "$config/umbriel/config.toml"; then
    if [ -e "$config/umbriel/config.toml" ]; then
        mv "$config/umbriel/config.toml" "$config/umbriel/config.toml.before-$now"
        say "Your configuration of Umbriel is in config.toml.before-$now" "Tu configuración de Umbriel está en config.toml.before-$now"
    fi
    # The keyboard is the one chosen on installing Debian.
    XKBMODEL='' XKBLAYOUT='' XKBVARIANT='' XKBOPTIONS=''
    [ ! -r /etc/default/keyboard ] || . /etc/default/keyboard
    {
        echo '# Your configuration of Umbriel. What is here wins over the included file.'
        echo '# All the options: https://docs.noctalia.dev/umbriel/'
        echo '[include]'
        echo 'files = ["~/shell/config/umbriel.toml"]'
        echo
        echo '[input.keyboard]'
        echo "layout = \"${XKBLAYOUT:-us}\""
        [ -z "$XKBVARIANT" ] || echo "variant = \"$XKBVARIANT\""
        [ -z "$XKBOPTIONS" ] || echo "options = \"$XKBOPTIONS\""
    } > "$config/umbriel/config.toml"
fi
portal="$config/xdg-desktop-portal-umbriel/config.toml"
if [ ! -e "$portal" ]; then
    cat > "$portal" <<END
# While the virtual screen of the shell is on, applications that ask for a screen get that one.
[screencast]
chooser_cmd = "$HOME/shell/screen-picker.py"
END
fi
xdg-user-dirs-update || true

step "Checking" "Comprobando"
/usr/local/bin/umbriel config validate -c "$config/umbriel/config.toml" \
    || fail "The configuration of Umbriel has errors." "La configuración de Umbriel tiene errores."
[ -e /dev/dri/card0 ] || [ -e /dev/dri/card1 ] || say "Warning: there is no graphics driver working. An NVIDIA or a very new card may need its own." \
    "Aviso: no hay ningún controlador gráfico funcionando. Una NVIDIA o una tarjeta muy nueva puede necesitar el suyo."
step "Ready. Restart the computer and log in." "Listo. Reinicia el equipo e inicia sesión."
say "Tap Super to open the launcher; hold it to see the window buttons. Super+Enter opens a terminal, and Super+F1 all the shortcuts." \
    "Toca Super para abrir el cajón de apps; mantenlo para ver los botones de ventana. Super+Intro abre una terminal, y Super+F1 todos los atajos."
