# Login screen.
. "$(dirname "$0")/../common.sh"

step "Login screen" "Pantalla de inicio de sesión"
if [ -e /etc/systemd/system/display-manager.service ] && ! grep -qs umbriel-edit /etc/greetd/config.toml; then
    say "There is one already: choose \"Umbriel Edit\" in it." "Ya hay una: elige \"Umbriel Edit\" en ella."
else
    apt_install greetd tuigreet
    [ -e "$state/greetd.before" ] || run cp /etc/greetd/config.toml "$state/greetd.before"
    run install -d -o _greetd -g _greetd -m 755 /var/cache/tuigreet
    put /etc/greetd/config.toml <<'END'
# Written by the installer of umbriel-edit.
[terminal]
vt = 7

[default_session]
command = "tuigreet --time --remember --remember-user-session --asterisks --sessions /usr/local/share/wayland-sessions:/usr/share/wayland-sessions --cmd /usr/local/bin/start-umbriel"
user = "_greetd"
END
    run systemctl enable greetd.service
    run systemctl set-default graphical.target
fi

