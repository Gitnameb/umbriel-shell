import QtQuick
import Quickshell

// Searches for new Bluetooth devices while it is on screen, and pairs the one that is clicked.
Column {
    id: root
    property bool active: false
    // Only a search started here is stopped.
    property bool searching: false
    signal paired()

    onActiveChanged: {
        if (!BluetoothDevices.adapter) {
            return;
        }
        if (active) {
            searching = !BluetoothDevices.adapter.discovering;
            BluetoothDevices.adapter.discovering = true;
        } else if (searching) {
            searching = false;
            BluetoothDevices.adapter.discovering = false;
        }
    }
    spacing: 2

    Hint { width: root.width; height: 34; text: Translations.t.searchingDevices }
    Repeater {
        model: ScriptModel { values: root.active ? BluetoothDevices.nearby : [] }
        ListRow {
            id: row
            required property var modelData
            required property int index
            property bool isPairing: false
            width: root.width
            first: index === 0
            last: index === BluetoothDevices.nearby.length - 1
            glyph: BluetoothDevices.glyph(modelData)
            title: modelData.name
            status: modelData.pairing ? Translations.t.pairing : ""
            onClicked: {
                isPairing = true;
                modelData.pair();
            }
            Connections {
                target: row.modelData
                function onPairedChanged() {
                    if (row.isPairing && row.modelData.paired) {
                        row.isPairing = false;
                        row.modelData.trusted = true;
                        row.modelData.connect();
                        root.paired();
                    }
                }
            }
        }
    }
}
