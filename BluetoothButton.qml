import QtQuick
import Quickshell.Bluetooth

// Bluetooth: accent colored when something is connected.
ShellButton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connectedDevices: (adapter?.devices.values ?? []).filter(d => d.connected)

    visible: adapter !== null
    glyph: "bluetooth"
    textColor: !adapter?.enabled ? Theme.mutedText : connectedDevices.length > 0 ? Theme.accent : Theme.text
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: `Bluetooth: ${root.connectedDevices.map(d => d.name).join(", ") || Translations.t.notConnected}`
    }
    BarMenu {
        id: menu
        anchorItem: root
        BluetoothList { active: menu.visible }
    }
}
