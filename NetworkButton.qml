import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking

// Cable, phone over USB, mobile network, Wi-Fi, hotspot and Bluetooth in one button. What is connected shows as usual, what is on without any use is dimmed, and
// what is off is not there. Its menu has a page for each.
ShellButton {
    id: root
    readonly property var cable: Wired.cable
    readonly property bool hasCable: Wired.hasCable
    readonly property bool isConnected: hasCable || Wired.hasPhone || Mobile.isConnected || Wifi.network !== null
    readonly property string phoneStatus: Wired.hasPhone ? Wired.phoneName || Translations.t.connected
        : Wired.phone?.state === ConnectionState.Connecting ? Translations.t.connecting : Translations.t.notConnected
    readonly property string cableStatus: !cable ? "" : hasCable ? `${Translations.t.connected} · ${cable.linkSpeed} Mb/s`
        : cable.state === ConnectionState.Connecting ? Translations.t.connecting
        : cable.hasLink ? Translations.t.notConnected : Translations.t.cableUnplugged
    readonly property string wifiStatus: !Wifi.isOn ? Translations.t.off : Hotspot.isOn ? Translations.t.pausedByHotspot : Wifi.network?.name ?? Translations.t.notConnected
    readonly property string hotspotStatus: [Hotspot.name, Hotspot.clientCount > 0 ? Translations.t.connectedCount.arg(Hotspot.clientCount) : ""]
        .filter(text => text).join(" · ")
    readonly property bool isIdleWifi: Wifi.device !== null && Wifi.isOn && !Wifi.network && !Hotspot.isOn
    readonly property bool isIdleBluetooth: BluetoothDevices.isOn && devices.length === 0
    readonly property bool hasBluetooth: Bluetooth.defaultAdapter !== null
    readonly property var devices: BluetoothDevices.paired.filter(d => d.connected)
    // With several devices, the one that will run out first.
    readonly property color batteryColor: Theme.batteryColor(Math.min(1, ...devices.filter(d => d.batteryAvailable).map(d => d.battery)))
    readonly property string bluetoothStatus: !BluetoothDevices.isOn ? Translations.t.off
        : devices.map(d => [d.name, BluetoothDevices.battery(d)].join(" ").trim()).join(", ") || Translations.t.notConnected
    // Page of the menu; empty for the list.
    property string page: ""

    visible: cable !== null || Wired.phone !== null || Mobile.available || Wifi.device !== null || hasBluetooth
    glyphs: {
        const connected = Airplane.isOn ? [{ name: "airplane", color: Theme.text }] : isConnected ? [] : [{ name: "offline", color: Theme.text }];
        if (hasCable) {
            connected.push({ name: "ethernet", color: Internet.color });
        }
        if (Wired.hasPhone) {
            connected.push({ name: "phone-cable", color: Internet.color });
        }
        if (Mobile.isOn) {
            connected.push({ name: "mobile", color: Mobile.isConnected ? Internet.color : Theme.idle });
        }
        if (Hotspot.isOn) {
            connected.push({ name: "hotspot", color: Hotspot.isUnused ? Theme.idle : Theme.text });
        } else if (Wifi.network) {
            connected.push({ name: Wifi.glyph, color: Internet.color });
        } else if (isIdleWifi) {
            connected.push({ name: "wifi-3", color: Theme.idle });
        }
        if (PrivateDns.isOn) {
            connected.push({ name: "dns", color: PrivateDns.isPaused ? Theme.idle : Theme.text });
        }
        if (Vpn.isOn) {
            connected.push({ name: "vpn", color: Theme.text });
        }
        if (BluetoothDevices.isOn) {
            connected.push({ name: "bluetooth", color: isIdleBluetooth ? Theme.idle : batteryColor });
        }
        return connected;
    }
    active: menu.visible
    isSplit: true
    grows: true
    property string shownPart: ""
    activePart: page !== "" && page === pageOf(shownPart) ? shownPart : ""
    function pageOf(name) {
        return name.startsWith("wifi") ? "wifi" : ({ ethernet: "cable", "phone-cable": "usb", bluetooth: "bluetooth" })[name] ?? "";
    }
    // Each icon opens its page, and those without one, the list.
    onPartClicked: name => {
        const shortcut = ({ hotspot: "hotspot", dns: "privateDns", vpn: "vpn" })[name];
        if (shortcut) {
            Menus.openPage(shortcut);
            return;
        }
        Menus.togglePart(menu, shownPart === name);
        shownPart = name;
        page = pageOf(name);
    }

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: {
            const name = root.partUnder?.name ?? "";
            const isUnused = (name === "hotspot" && Hotspot.isUnused) || (root.pageOf(name) === "wifi" && root.isIdleWifi) || (name === "bluetooth" && root.isIdleBluetooth)
                || (name === "mobile" && !Mobile.isConnected);
            const [title, status] = ({
                airplane: [Translations.t.airplaneMode], dns: [Translations.t.dns.name, PrivateDns.status], vpn: ["VPN", Vpn.connected.map(v => v.name).join(", ")], ethernet: [Translations.t.cable, root.cableStatus], "phone-cable": [Translations.t.usbInternet, root.phoneStatus],
                mobile: [Translations.t.mobileNetwork, Mobile.status], hotspot: [Translations.t.hotspot, root.hotspotStatus], bluetooth: ["Bluetooth", root.bluetoothStatus]
            })[name] ?? (root.pageOf(name) === "wifi" ? ["Wi-Fi", root.wifiStatus] : [Translations.t.notConnected]);
            const isInternet = root.isConnected && ["ethernet", "phone-cable", "mobile", "wifi"].includes(root.pageOf(name) === "wifi" ? "wifi" : name) && !isUnused;
            return [status ? `${title}: ${isUnused ? Translations.t.onUnused : status}` : title, isInternet ? Internet.text : ""].filter(text => text).join(" · ");
        }
    }
    BarMenu {
        id: menu
        anchorItem: root
        onVisibleChanged: {
            if (visible) {
                Mobile.refresh();
            } else {
                root.page = "";
            }
        }
        PageHeader {
            width: 300
            title: ({ cable: Translations.t.cable, usb: Translations.t.usbInternet, wifi: "Wi-Fi", bluetooth: "Bluetooth" })[root.page] ?? Translations.t.connections
            canGoBack: root.page !== ""
            onBack: root.page = ""
            hasOptions: root.page === "wifi" || root.page === "bluetooth"
            readonly property var wired: root.page === "cable" ? Wired.cable : root.page === "usb" ? Wired.phone : null
            hasSwitch: hasOptions || wired !== null && (wired.connected || wired.hasLink && wired.network !== null)
            checked: root.page === "wifi" ? Wifi.isOn : root.page === "bluetooth" ? BluetoothDevices.isOn : wired?.connected ?? false
            onToggled: {
                if (root.page === "wifi") {
                    Wifi.toggle();
                } else if (root.page === "bluetooth") {
                    BluetoothDevices.toggle();
                } else {
                    Wired.toggle(wired);
                }
            }
            onOptionsRequested: Menus.openPage(root.page)
        }
        ListRow {
            visible: root.page === "" && Internet.isMissing && root.isConnected
            width: 300
            glyph: "offline"
            glyphColor: Internet.color
            title: Internet.text
            status: Internet.asksToSignIn ? Translations.t.signInAbout : Translations.t.noInternetAbout
            enabled: Internet.asksToSignIn
            isPlain: !enabled
            endGlyph: enabled ? "open" : ""
            onClicked: {
                Internet.signIn();
                menu.visible = false;
            }
        }
        ListRow {
            visible: root.page === "" && root.cable !== null
            width: 300
            last: !phoneRow.visible && !mobileRow.visible && !wifiRow.visible && !hotspotRow.visible && !bluetoothRow.visible
            glyph: "ethernet"
            title: Translations.t.cable
            status: root.cableStatus
            active: root.hasCable
            endGlyph: "chevron-right"
            onClicked: root.page = "cable"
        }
        ListRow {
            id: phoneRow
            visible: root.page === "" && Wired.phone !== null
            width: 300
            first: root.cable === null
            last: !mobileRow.visible && !wifiRow.visible && !hotspotRow.visible && !bluetoothRow.visible
            glyph: "phone-cable"
            title: Translations.t.usbInternet
            status: root.phoneStatus
            active: Wired.hasPhone
            endGlyph: "chevron-right"
            onClicked: root.page = "usb"
        }
        ListRow {
            id: mobileRow
            visible: root.page === "" && Mobile.available
            width: 300
            first: root.cable === null && Wired.phone === null
            last: !wifiRow.visible && !hotspotRow.visible && !bluetoothRow.visible
            glyph: "mobile"
            title: Translations.t.mobileNetwork
            status: Mobile.status
            active: Mobile.isConnected
            hasSwitch: true
            checked: Mobile.isOn
            onClicked: Mobile.toggle()
        }
        ListRow {
            id: wifiRow
            visible: root.page === "" && Wifi.device !== null
            width: 300
            first: root.cable === null && Wired.phone === null && !Mobile.available
            last: !hotspotRow.visible && !bluetoothRow.visible
            glyph: Wifi.glyph
            title: "Wi-Fi"
            status: root.wifiStatus
            active: Wifi.network !== null
            endGlyph: "chevron-right"
            onClicked: root.page = "wifi"
        }
        ListRow {
            id: hotspotRow
            visible: root.page === "" && (Hotspot.available || Hotspot.isOn)
            width: 300
            first: false
            last: !bluetoothRow.visible
            glyph: "hotspot"
            title: Translations.t.hotspot
            status: Hotspot.isBusy ? Translations.t.connecting : Hotspot.isOn ? root.hotspotStatus : Translations.t.off
            active: Hotspot.isOn
            endGlyph: "chevron-right"
            onClicked: Menus.openPage("hotspot")
        }
        ListRow {
            id: bluetoothRow
            visible: root.page === "" && root.hasBluetooth
            width: 300
            first: root.cable === null && Wired.phone === null && !Mobile.available && Wifi.device === null
            glyph: "bluetooth"
            title: "Bluetooth"
            status: root.bluetoothStatus
            active: root.devices.length > 0
            endGlyph: "chevron-right"
            onClicked: root.page = "bluetooth"
        }
        Hint { visible: root.page === "cable" || root.page === "usb"; width: 300; text: root.page === "usb" ? root.phoneStatus : root.cableStatus }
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
