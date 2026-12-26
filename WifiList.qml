import QtQuick
import Quickshell
import Quickshell.Networking

// Turn Wi-Fi on and choose a network.
Column {
    id: root
    property int contentWidth: 260
    property int maxListHeight: 310
    // Whether it is on screen: networks are scanned meanwhile.
    property bool active: false

    onActiveChanged: Wifi.openLists += active ? 1 : -1
    Component.onDestruction: {
        if (active) {
            Wifi.openLists -= 1;
        }
    }
    width: contentWidth
    spacing: 2

    ShellButton {
        width: root.contentWidth
        focusable: true
        text: Wifi.isOn ? Translations.t.turnWifiOff : Translations.t.turnWifiOn
        onClicked: Wifi.toggle()
    }
    Rectangle { visible: Wifi.isOn; width: root.contentWidth; height: 1; color: Theme.highlight }
    ShellButton {
        visible: Wifi.isOn && Wifi.networks.length === 0
        width: root.contentWidth
        enabled: false
        text: Translations.t.searchingNetworks
        textColor: Theme.mutedText
    }
    ListView {
        visible: Wifi.isOn && Wifi.networks.length > 0
        width: root.contentWidth
        height: Math.min(contentHeight, root.maxListHeight)
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Wifi.networks }
        delegate: ShellButton {
            id: row
            required property var modelData
            width: root.contentWidth
            maxWidth: root.contentWidth - 24
            focusable: true
            glyph: `wifi-${Wifi.level(modelData)}`
            text: modelData.state === ConnectionState.Connecting ? `${modelData.name} · ${Translations.t.connecting}` : modelData.name
            // New enterprise networks need more than a password.
            enabled: modelData.known || Wifi.isOpenNetwork(modelData) || Wifi.usesPassword(modelData)
            textColor: modelData.connected ? Theme.accent : enabled ? Theme.text : Theme.mutedText
            onClicked: Wifi.toggleConnection(modelData)
            Glyph {
                visible: !Wifi.isOpenNetwork(row.modelData)
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                size: 14
                name: "lock"
                color: Theme.mutedText
            }
        }
    }
}
