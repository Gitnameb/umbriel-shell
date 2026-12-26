import QtQuick
import Quickshell

// Known Bluetooth devices: a click connects or disconnects them.
Column {
    id: root
    // Whether each one has a gear for its options.
    property bool hasOptions: false
    signal optionsRequested(var device)

    spacing: 2

    Repeater {
        model: ScriptModel { values: BluetoothDevices.isOn ? BluetoothDevices.paired : [] }
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === BluetoothDevices.paired.length - 1
            glyph: BluetoothDevices.glyph(modelData)
            title: modelData.name
            status: BluetoothDevices.status(modelData)
            detail: BluetoothDevices.battery(modelData)
            detailColor: Theme.batteryColor(modelData.battery)
            active: modelData.connected
            hasOptions: root.hasOptions && modelData.paired
            onClicked: BluetoothDevices.toggleConnection(modelData)
            onOptionsRequested: root.optionsRequested(modelData)
        }
    }
    Hint {
        visible: !BluetoothDevices.isOn || BluetoothDevices.paired.length === 0
        width: root.width
        text: BluetoothDevices.isOn ? Translations.t.noDevices : Translations.t.isOff.arg("Bluetooth")
    }
}
