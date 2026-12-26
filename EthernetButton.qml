import QtQuick
import Quickshell.Networking

// Wired network; dimmed when not connected.
ShellButton {
    id: root
    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
    readonly property string status: !device ? "" : device.connected ? `${Translations.t.connected} · ${device.linkSpeed} Mb/s`
        : device.state === ConnectionState.Connecting ? Translations.t.connecting
        : device.hasLink ? Translations.t.notConnected : Translations.t.cableUnplugged

    visible: device !== null
    glyph: "ethernet"
    textColor: device?.connected ? Theme.text : Theme.mutedText
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip { anchorItem: root; visible: root.hovered && !menu.visible; text: `Ethernet: ${root.status}` }
    BarMenu {
        id: menu
        anchorItem: root
        ShellButton {
            width: 230
            enabled: false
            text: root.status
            textColor: Theme.mutedText
        }
        ShellButton {
            readonly property bool isConnected: root.device?.connected ?? false
            visible: isConnected || (root.device?.hasLink && root.device?.network) ? true : false
            width: 230
            text: isConnected ? Translations.t.disconnect : Translations.t.connect
            onClicked: {
                menu.visible = false;
                if (isConnected) {
                    root.device.disconnect();
                } else {
                    root.device.network.connect();
                }
            }
        }
    }
}
