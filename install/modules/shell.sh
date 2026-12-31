# The files of the user: the shell and its configuration. It runs without root.
. "$(dirname "$0")/../common.sh"
here=$(cd "$(dirname "$0")/../.." && pwd)

step "Installing the shell" "Instalando la shell"
if [ -n "${DRY:-}" ]; then
    printf '  + %s -> ~/shell\n  + ~/.config/umbriel, ~/.config/xdg-desktop-portal-umbriel\n' "$here"
    exit 0
fi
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
# "Edit as administrator": text files of the system can be edited too.
"$HOME/shell/edit-as-admin.py" --install || true
# A double click on a .deb file installs it.
"$HOME/shell/deb-install.py" --install || true
# And so does the button of Flathub.
"$HOME/shell/flatpak-install.py" --install || true
# The programs that open with the session wait for the tray.
"$HOME/shell/autostart.py" --install || true

step "Checking" "Comprobando"
if [ ! -x /usr/local/bin/umbriel ]; then
    say "Umbriel is not installed yet." "Umbriel todavía no está instalado."
    exit 0
fi
/usr/local/bin/umbriel config validate -c "$config/umbriel/config.toml" \
    || fail "The configuration of Umbriel has errors." "La configuración de Umbriel tiene errores."
