# Hands the network over to NetworkManager.
. "$(dirname "$0")/../common.sh"

step "Network" "Red"
run python3 -I "$(dirname "$0")/network.py" "$state"
run systemctl enable NetworkManager.service bluetooth.service
# Private DNS without a password for the person at the computer, who can already change the networks. Only root can change what it runs.
run install -D -m 755 -o root -g root "$(dirname "$0")/../../private-dns-root.py" /usr/local/lib/umbriel-edit/private-dns
put /etc/polkit-1/actions/io.github.umbriel-edit.private-dns.policy <<'END'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN" "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
<policyconfig>
  <action id="io.github.umbriel-edit.private-dns">
    <description>Change the private DNS</description>
    <description xml:lang="es">Cambiar el DNS privado</description>
    <message>Authentication is required to change the private DNS</message>
    <message xml:lang="es">Hace falta permiso para cambiar el DNS privado</message>
    <defaults><allow_any>auth_admin</allow_any><allow_inactive>auth_admin</allow_inactive><allow_active>yes</allow_active></defaults>
    <annotate key="org.freedesktop.policykit.exec.path">/usr/local/lib/umbriel-edit/private-dns</annotate>
  </action>
</policyconfig>
END
# It does not look at a folder that was not there when it started.
run systemctl reload polkit.service || true
