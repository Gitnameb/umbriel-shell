# Login screen.
. "$(dirname "$0")/../common.sh"
here=$(cd "$(dirname "$0")/../.." && pwd)
screen="$state/login"
looks=/var/lib/umbriel-edit/login

step "Login screen" "Pantalla de inicio de sesión"
unit=/etc/systemd/system/greetd.service.d/zz-umbriel-edit.conf
if [ -e /etc/systemd/system/display-manager.service ] && [ ! -e "$unit" ] && ! grep -qs umbriel-edit /etc/greetd/config.toml && [ -z "${replace_login:-}" ]; then
    say "There is one already: choose \"Umbriel Edit\" in it. To use the one of this shell instead:  ./install.sh --only login --replace-login" \
        "Ya hay una: elige \"Umbriel Edit\" en ella. Para usar la de esta shell en su lugar:  ./install.sh --only login --replace-login"
    exit 0
fi
# tuigreet is the one left if ours cannot be shown.
apt_install greetd tuigreet
# For uninstall.sh: the one there was, if any.
if [ ! -e "$unit" ] && [ -z "${DRY:-}" ]; then
    readlink /etc/systemd/system/display-manager.service > "$state/login.before" || true
fi
run install -d -o _greetd -g _greetd -m 755 /var/cache/tuigreet

# A copy of its own, as it runs before the session: that of each person can only be read, and must only be changed, by them.
run rm -rf "$screen.new"
run mkdir -p "$screen.new"
if [ -n "${DRY:-}" ]; then echo "  + cp $here/*.qml *.py login.sh $screen.new"; else cp "$here"/*.qml "$here"/*.py "$here/login.sh" "$screen.new/"; fi
# Umbriel can be in the folders of one person, and this screen cannot read them.
own="$(getent passwd "$user" | cut -d: -f6)/.local/share/umbriel-edit/umbriel"
if [ ! -x /usr/local/bin/umbriel ] && [ -x "$own" ]; then run cp "$own" "$screen.new/umbriel"; fi
run chmod -R u=rwX,go=rX "$screen.new"
run chown -R root:root "$screen.new"
run chmod 755 "$screen.new/login.sh" "$screen.new/boot-disks.py"
run rm -rf "$screen"
run mv "$screen.new" "$screen"

# To choose from it another disk to start from, as with the key that some computers have for that. Only this program, and only for this screen.
put /etc/polkit-1/rules.d/49-umbriel-edit-login.rules <<END
// Written by the installer of umbriel-edit.
polkit.addRule(function(action, subject) {
    if (action.id == "org.freedesktop.policykit.exec" && action.lookup("program") == "$screen/boot-disks.py" && subject.user == "_greetd") {
        return polkit.Result.YES;
    }
});
END

# Where the shell of each person leaves a copy of their wallpaper and colors, for this screen.
run mkdir -p "$looks"
getent passwd | while IFS=: read -r name _ uid group _ _ program; do
    case "$program" in */nologin | */false) continue ;; esac
    [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] || continue
    run install -d -o "$name" -g "$group" -m 755 "$looks/$name"
done

# Nothing of what a desktop starts is of use there, such as programs that open by themselves. Nor the sound: it would set a volume of its own.
home=$(getent passwd _greetd | cut -d: -f6)
units="${home:-/var/lib/greetd}/.config/systemd/user"
run install -d -o _greetd -g _greetd -m 755 "${units%/systemd/user}" "${units%/user}" "$units"
for service in pipewire.socket pipewire.service pipewire-pulse.socket pipewire-pulse.service wireplumber.service filter-chain.service umbriel-session.target; do
    run ln -sfn /dev/null "$units/$service"
done

# In files of its own: the configuration that greetd had stays as it was.
put /etc/greetd/umbriel-edit.toml <<END
# Written by the installer of umbriel-edit.
[terminal]
vt = 7

[default_session]
command = "$screen/login.sh"
user = "_greetd"
END
put "$unit" <<'END'
# Written by the installer of umbriel-edit.
[Service]
ExecStart=
ExecStart=/usr/sbin/greetd --config /etc/greetd/umbriel-edit.toml
END
run ln -sfn /usr/lib/systemd/system/greetd.service /etc/systemd/system/display-manager.service
run systemctl daemon-reload
run systemctl set-default graphical.target
