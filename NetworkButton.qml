import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking

// Cable, Wi-Fi, hotspot and Bluetooth in one button, that only shows what is connected, or that there is no internet. Its menu has
// a page for each.
ShellButton {
    id: root
    readonly property var cables: Networking.devices.values.filter(d => d.type === DeviceType.Wired)
    readonly property var cable: cables.find(d => d.connected) ?? cables[0] ?? null
    readonly property bool hasCable: cable?.connected ?? false
    readonly property string cableStatus: !cable ? "" : hasCable ? `${Translations.t.connected} · ${cable.linkSpeed} Mb/s`
        : cable.state === ConnectionState.Connecting ? Translations.t.connecting
        : cable.hasLink ? Translations.t.notConnected : Translations.t.cableUnplugged
    readonly property string wifiStatus: !Wifi.isOn ? Translations.t.off : Wifi.network?.name ?? Translations.t.notConnected
    // A network can be connected and not reach it; the system only tells when it is set up to check it.
    readonly property bool hasInternet: (hasCable || Wifi.network !== null)
        && ![NetworkConnectivity.None, NetworkConnectivity.Portal, NetworkConnectivity.Limited].includes(Networking.connectivity)
    readonly property bool hasBluetooth: Bluetooth.defaultAdapter !== null
    readonly property var devices: BluetoothDevices.paired.filter(d => d.connected)
    // With several devices, the one that will run out first.
    readonly property color batteryColor: Theme.batteryColor(Math.min(1, ...devices.filter(d => d.batteryAvailable).map(d => d.battery)))
    readonly property string bluetoothStatus: !BluetoothDevices.isOn ? Translations.t.off
        : devices.map(d => [d.name, BluetoothDevices.battery(d)].join(" ").trim()).join(", ") || Translations.t.notConnected
    // Page of the menu; empty for the list.
    property string page: ""

    visible: cable !== null || Wifi.device !== null || hasBluetooth
    glyphs: {
        const connected = hasInternet ? [] : [{ name: "offline", color: Theme.text }];
        if (hasCable) {
            connected.push({ name: "ethernet", color: Theme.text });
        }
        if (Hotspot.isOn) {
            connected.push({ name: "hotspot", color: Theme.text });
        } else if (Wifi.network) {
            connected.push({ name: Wifi.glyph, color: Theme.text });
        }
        if (devices.length > 0) {
            connected.push({ name: "bluetooth", color: batteryColor });
        }
        return connected;
    }
    active: menu.visible
    onClicked: Menus.toggle(menu)

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: [
            root.hasInternet ? "" : Translations.t.noInternet,
            root.hasCable ? `${Translations.t.cable}: ${root.cableStatus}` : "",
            Hotspot.isOn ? `${Translations.t.hotspot}: ${Hotspot.name}` : Wifi.network ? `Wi-Fi: ${Wifi.network.name}` : "",
            root.devices.length > 0 ? `Bluetooth: ${root.bluetoothStatus}` : ""
        ].filter(text => text).join(" · ")
    }
    BarMenu {
        id: menu
        anchorItem: root
        onVisibleChanged: {
            if (visible) {
                root.page = "";
            }
        }
        PageHeader {
            width: 300
            title: ({ cable: Translations.t.cable, wifi: "Wi-Fi", bluetooth: "Bluetooth" })[root.page] ?? Translations.t.connections
            canGoBack: root.page !== ""
            onBack: root.page = ""
            hasOptions: root.page === "wifi" || root.page === "bluetooth"
            hasSwitch: hasOptions || root.page === "cable" && (root.hasCable || (root.cable?.hasLink ?? false) && root.cable.network !== null)
            checked: root.page === "wifi" ? Wifi.isOn : root.page === "bluetooth" ? BluetoothDevices.isOn : root.hasCable
            onToggled: {
                if (root.page === "wifi") {
                    Wifi.toggle();
                } else if (root.page === "bluetooth") {
                    BluetoothDevices.toggle();
                } else if (root.hasCable) {
                    root.cable.disconnect();
                } else {
                    root.cable.network.connect();
                }
            }
            onOptionsRequested: Menus.openPage(root.page)
        }
        ListRow {
            visible: root.page === "" && root.cable !== null
            width: 300
            last: !wifiRow.visible && !hotspotRow.visible && !bluetoothRow.visible
            glyph: "ethernet"
            title: Translations.t.cable
            status: root.cableStatus
            active: root.hasCable
            endGlyph: "chevron-right"
            onClicked: root.page = "cable"
        }
        ListRow {
            id: wifiRow
            visible: root.page === "" && Wifi.device !== null && !Hotspot.isOn
            width: 300
            first: root.cable === null
            last: !bluetoothRow.visible
            glyph: Wifi.glyph
            title: "Wi-Fi"
            status: root.wifiStatus
            active: Wifi.network !== null
            endGlyph: "chevron-right"
            onClicked: root.page = "wifi"
        }
        ListRow {
            id: hotspotRow
            visible: root.page === "" && Hotspot.isOn
            width: 300
            first: root.cable === null
            last: !bluetoothRow.visible
            glyph: "hotspot"
            title: Translations.t.hotspot
            status: Hotspot.name
            active: true
            endGlyph: "chevron-right"
            onClicked: Menus.openPage("hotspot")
        }
        ListRow {
            id: bluetoothRow
            visible: root.page === "" && root.hasBluetooth
            width: 300
            first: root.cable === null && Wifi.device === null
            glyph: "bluetooth"
            title: "Bluetooth"
            status: root.bluetoothStatus
            active: root.devices.length > 0
            endGlyph: "chevron-right"
            onClicked: root.page = "bluetooth"
        }
        Hint { visible: root.page === "cable"; width: 300; text: root.cableStatus }
        ScrollColumn {
            visible: root.page === "wifi" || root.page === "bluetooth"
            width: 300
            maxHeight: 370
            WifiList { visible: root.page === "wifi"; width: parent.width; active: menu.visible && root.page === "wifi" }
            BluetoothList { visible: root.page === "bluetooth"; width: parent.width }
        }
    }
    Connections {
        target: Wifi
        function onAboutToAskPassword() { menu.visible = false; }
    }
}
