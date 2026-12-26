import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Turn Bluetooth on, connect known devices and search for new ones.
Column {
    id: root
    property int contentWidth: 260
    property int maxListHeight: 310
    property bool active: false
    // Only a search started by this list is stopped.
    property bool searching: false
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool isOn: adapter?.enabled ?? false
    readonly property var devices: [...(adapter?.devices.values ?? [])]
        .filter(d => d.paired || d.connected || (adapter.discovering && d.deviceName !== ""))
        .sort((a, b) => b.paired - a.paired || a.name.localeCompare(b.name))

    onActiveChanged: {
        if (!active && searching) {
            searching = false;
            adapter.discovering = false;
        }
    }
    width: contentWidth
    spacing: 2

    ShellButton {
        width: root.contentWidth
        focusable: true
        text: root.isOn ? Translations.t.turnBluetoothOff : Translations.t.turnBluetoothOn
        onClicked: root.adapter.enabled = !root.isOn
    }
    Rectangle { visible: root.isOn; width: root.contentWidth; height: 1; color: Theme.highlight }
    ListView {
        visible: root.isOn && count > 0
        width: root.contentWidth
        height: Math.min(contentHeight, root.maxListHeight)
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: root.devices }
        delegate: ShellButton {
            id: row
            required property var modelData
            property bool isPairing: false
            readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
            width: root.contentWidth
            maxWidth: root.contentWidth - (battery.visible ? battery.width + 8 : 0)
            focusable: true
            text: modelData.name + (busy ? ` · ${Translations.t.connecting}` : "")
            textColor: modelData.connected ? Theme.accent : modelData.paired ? Theme.text : Theme.mutedText
            onClicked: {
                if (modelData.connected) {
                    modelData.disconnect();
                } else if (modelData.paired) {
                    modelData.connect();
                } else {
                    isPairing = true;
                    modelData.pair();
                }
            }
            Text {
                id: battery
                visible: row.modelData.connected && row.modelData.batteryAvailable
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: `${Math.round(row.modelData.battery * 100)}%`
                color: Theme.batteryColor(row.modelData.battery)
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            Connections {
                target: row.modelData
                function onPairedChanged() {
                    if (row.isPairing && row.modelData.paired) {
                        row.isPairing = false;
                        row.modelData.trusted = true;
                        row.modelData.connect();
                    }
                }
            }
        }
    }
    ShellButton {
        visible: root.isOn
        width: root.contentWidth
        focusable: true
        text: root.adapter?.discovering ? Translations.t.searchingDevices : Translations.t.searchDevices
        textColor: Theme.mutedText
        onClicked: {
            root.searching = !root.adapter.discovering;
            root.adapter.discovering = root.searching;
        }
    }
}
