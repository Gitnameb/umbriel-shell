import QtQuick
import Quickshell

// Wi-Fi networks in range: a click connects or disconnects them.
Column {
    id: root
    // Whether it is on screen: networks are scanned meanwhile.
    property bool active: false
    // Whether the saved ones have a gear for their options.
    property bool hasOptions: false
    signal optionsRequested(var network)

    onActiveChanged: Wifi.openLists += active ? 1 : -1
    Component.onDestruction: {
        if (active) {
            Wifi.openLists -= 1;
        }
    }
    spacing: 2

    Hint {
        visible: Wifi.isUsedByHotspot
        width: root.width
        text: Translations.t.wifiUsedByHotspot
    }
    Repeater {
        model: ScriptModel { values: Wifi.isOn ? Wifi.networks : [] }
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === Wifi.networks.length - 1
            glyph: `wifi-${Wifi.level(modelData)}`
            title: modelData.name
            status: Wifi.status(modelData)
            active: modelData.connected
            // New enterprise networks need more than a password.
            enabled: modelData.known || Wifi.isOpenNetwork(modelData) || Wifi.usesPassword(modelData)
            endGlyph: modelData.known || Wifi.isOpenNetwork(modelData) ? "" : "lock"
            hasOptions: root.hasOptions && modelData.known
            onClicked: Wifi.toggleConnection(modelData)
            onOptionsRequested: root.optionsRequested(modelData)
        }
    }
    Hint {
        visible: !Wifi.isOn || Wifi.networks.length === 0 && !Wifi.isUsedByHotspot
        width: root.width
        text: Wifi.isOn ? Translations.t.searchingNetworks : Translations.t.isOff.arg("Wi-Fi")
    }
}
