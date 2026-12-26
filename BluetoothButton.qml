import QtQuick
import Quickshell.Bluetooth

// Bluetooth: dimmed with nothing connected, and colored when a connected device is running out of battery.
ShellButton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connectedDevices: (adapter?.devices.values ?? []).filter(d => d.connected)
    // With several devices, the one that will run out first.
    readonly property var batteries: connectedDevices.filter(d => d.batteryAvailable).map(d => d.battery)

    visible: adapter !== null
    glyph: "bluetooth"
    textColor: connectedDevices.length === 0 ? Theme.mutedText : Theme.batteryColor(Math.min(1, ...batteries))
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        function describe(device) {
            return device.batteryAvailable ? `${device.name} ${Math.round(device.battery * 100)}%` : device.name;
        }
        text: `Bluetooth: ${root.connectedDevices.map(describe).join(", ") || Translations.t.notConnected}`
    }
    BarMenu {
        id: menu
        anchorItem: root
        BluetoothList { active: menu.visible }
    }
}
