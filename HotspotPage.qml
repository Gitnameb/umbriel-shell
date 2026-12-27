import QtQuick

// Code to connect to the hotspot, its name and password, and what turning it on means.
Column {
    id: root
    spacing: 10

    QrCode {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Hotspot.isOn && !Hotspot.isBusy ? Wifi.shareText(Hotspot.name, Hotspot.password) : ""
    }
    Hint { visible: Hotspot.isOn && !Hotspot.isBusy; width: parent.width; height: implicitHeight; text: Translations.t.scanToConnect }
    Column {
        width: parent.width
        spacing: 2
        EditRow {
            width: parent.width
            last: false
            label: Translations.t.name
            value: Hotspot.name
            minimumLength: 1
            maximumLength: 32
            onEdited: text => Hotspot.save(text, Hotspot.password, false)
        }
        EditRow {
            width: parent.width
            first: false
            label: Translations.t.password
            value: Hotspot.password
            minimumLength: 8
            maximumLength: 63
            onEdited: text => Hotspot.save(Hotspot.name, text, false)
        }
    }
    Hint {
        width: parent.width
        height: implicitHeight + 16
        color: Hotspot.failed ? Theme.warning : Theme.mutedText
        text: Hotspot.failed ? Translations.t.hotspotFailed
            : Hotspot.isBusy ? Translations.t.connecting
            : Hotspot.cutsWifi && !Hotspot.hasCable ? Translations.t.hotspotCutsInternet
            : Hotspot.cutsWifi ? Translations.t.hotspotCutsWifi
            : Hotspot.hasCable ? Translations.t.hotspotSharesCable : Translations.t.hotspotNoInternet
    }
}
