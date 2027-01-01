import QtQuick

// Which one, and whether it rests while a VPN is connected.
Column {
    id: root
    spacing: 8
    Component.onCompleted: PrivateDns.read()

    PrivateDnsList { visible: PrivateDns.available; width: parent.width }
    ListRow {
        visible: PrivateDns.available
        width: parent.width
        title: Translations.t.dns.rests
        status: !PrivateDns.isFree ? Translations.t.dns.needsInstaller : PrivateDns.isPaused ? Translations.t.dns.paused : Translations.t.dns.restsAbout
        enabled: PrivateDns.isOn && PrivateDns.isFree
        hasSwitch: true
        checked: Settings.privateDnsRestsWithVpn
        onClicked: Settings.privateDnsRestsWithVpn = !checked
    }
    Hint { width: parent.width; height: implicitHeight + 8; text: PrivateDns.available ? Translations.t.dns.about : Translations.t.dns.missing }
}
