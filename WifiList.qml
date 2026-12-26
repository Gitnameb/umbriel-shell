import QtQuick
import Quickshell
import Quickshell.Networking

// Turn Wi-Fi on, and choose or forget a network.
Column {
    id: root
    property int contentWidth: 260
    property int maxListHeight: 310
    // Whether it is on screen: networks are scanned meanwhile.
    property bool active: false
    // Where there is another title, the switch goes there.
    property bool showHeader: true
    // Name of the network showing its options.
    property string expandedNetwork: ""

    onActiveChanged: {
        Wifi.openLists += active ? 1 : -1;
        expandedNetwork = "";
    }
    Component.onDestruction: {
        if (active) {
            Wifi.openLists -= 1;
        }
    }
    width: contentWidth
    spacing: 2

    ListHeader {
        visible: root.showHeader
        width: root.contentWidth
        title: "Wi-Fi"
        checked: Wifi.isOn
        onToggled: Wifi.toggle()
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
        delegate: OptionsRow {
            id: row
            required property var modelData
            width: root.contentWidth
            glyph: `wifi-${Wifi.level(modelData)}`
            text: modelData.state === ConnectionState.Connecting ? `${modelData.name} · ${Translations.t.connecting}` : modelData.name
            // New enterprise networks need more than a password.
            pressable: modelData.known || Wifi.isOpenNetwork(modelData) || Wifi.usesPassword(modelData)
            textColor: modelData.connected ? Theme.accent : pressable ? Theme.text : Theme.mutedText
            detailGlyph: Wifi.isOpenNetwork(modelData) ? "" : "lock"
            hasOptions: modelData.known
            expanded: root.expandedNetwork === modelData.name
            onExpandToggled: root.expandedNetwork = expanded ? "" : modelData.name
            onClicked: Wifi.toggleConnection(modelData)
            ConfirmButton {
                width: parent.width
                label: Translations.t.forgetNetwork
                onConfirmed: row.modelData.forget()
            }
        }
    }
}
