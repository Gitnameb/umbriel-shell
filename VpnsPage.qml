import QtQuick

// The VPNs. The header has the button to add another one.
Column {
    id: root
    signal vpnRequested(string uuid)
    spacing: 8
    Component.onCompleted: Vpn.refresh()
    // What went wrong is told once.
    Component.onDestruction: Vpn.addFailed = false

    VpnList {
        visible: Vpn.available
        width: parent.width
        hasOptions: true
        onOptionsRequested: uuid => root.vpnRequested(uuid)
    }
    Hint {
        visible: !Vpn.available || Vpn.addFailed
        width: parent.width
        height: implicitHeight + 8
        color: Vpn.addFailed ? Theme.warning : Theme.mutedText
        text: Vpn.addFailed ? Translations.t.vpn.addFailed : Translations.t.vpn.none
    }
}
