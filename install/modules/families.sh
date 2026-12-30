# Programs of the same family need the same version, also in 32 bits for Steam or Wine. If some come from the backports and apt looks for the
# others in Debian 13, it refuses to install them. This makes each family stay together, and apt runs it again after every change.
. "$(dirname "$0")/../common.sh"

echo "$families" | put "$state/families"
if [ "$families" = off ] || is_testing; then
    # Testing has no backports, and all its versions go together.
    run rm -f /etc/apt/apt.conf.d/90umbriel-edit /etc/apt/preferences.d/umbriel-edit "$state/families.sh"
    is_testing || say "The families of the backports are not kept together: apt may refuse to install some programs." \
        "Las familias de los backports no se mantienen juntas: apt puede negarse a instalar algunos programas."
    exit 0
fi
step "Keeping the programs of the backports together" "Manteniendo juntos los programas de los backports"
put "$state/families.sh" 755 <<'END'
#!/bin/sh
# Written by the installer of umbriel-edit. What already comes from the backports goes on coming from there, with the rest of its family.
# To turn it off: ./install.sh --only families --families off
export LC_ALL=C
new=/etc/apt/umbriel-edit.new
# The first ones are those that the desktop will need, for the first installation.
families=$({
    printf '%s\n' mesa libdrm wayland wayland-protocols libxkbcommon libinput pixman libdisplay-info wlroots
    dpkg-query -W -f '${source:Package} ${Version}\n' | sed -n 's/ .*~bpo[0-9]*+[0-9]*$//p'
} | sort -u | sed 's/.*/ src:&:any/' | tr -d '\n')
{
    echo "# Written by $0 after each change of the packages."
    printf 'Package:%s\nPin: release n=trixie-backports\nPin-Priority: 500\n' "$families"
} > "$new" && mv "$new" /etc/apt/preferences.d/umbriel-edit
END
put /etc/apt/apt.conf.d/90umbriel-edit <<END
// Written by the installer of umbriel-edit. A failure here must not stop apt.
DPkg::Post-Invoke { "[ ! -x $state/families.sh ] || $state/families.sh || true"; };
END
run "$state/families.sh"
