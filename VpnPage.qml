import QtQuick

// One VPN: connect it, its user and password, and forget it.
Column {
    id: root
    property string uuid: ""
    readonly property var vpn: Vpn.find(uuid)
    signal gone()
    onVpnChanged: {
        if (!vpn) {
            Qt.callLater(gone);
        }
    }

    ItemPage {
        width: parent.width
        glyph: "vpn"
        name: root.vpn?.name ?? ""
        status: root.vpn ? `${Vpn.kindName(root.vpn)} · ${Vpn.status(root.vpn)}` : ""
        connected: root.vpn?.state === "connected"
        onConnectionToggled: Vpn.toggle(root.vpn)
        onForgotten: Vpn.remove(root.vpn)
        EditRow {
            visible: root.vpn?.needsLogin ?? false
            width: parent.width
            last: false
            label: Translations.t.vpn.user
            value: root.vpn?.user ?? ""
            minimumLength: 1
            maximumLength: 200
            onEdited: text => Vpn.login(root.vpn, text, "")
        }
        EditRow {
            visible: root.vpn?.needsLogin ?? false
            width: parent.width
            first: false
            label: Translations.t.password
            isSecret: true
            placeholder: root.vpn?.hasPassword ? "••••••••" : Translations.t.vpn.enterSaves
            minimumLength: 1
            maximumLength: 200
            onEdited: text => Vpn.login(root.vpn, root.vpn.user, text)
        }
    }
}
