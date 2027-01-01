import QtQuick
import Quickshell.Bluetooth

// Quick settings: tiles, brightness and sound. Some of them open a page with a list of networks or devices.
Item {
    id: root
    property bool open: false
    onOpenChanged: {
        tiles.reset();
        if (open) {
            Vpn.refresh();
        }
    }
    // Key of the open page; empty for the tiles.
    property string page: ""
    // The device or network of the page about a single one.
    property var item: null
    // "parent" is where the way back leads; without it, to the tile that opened the page.
    readonly property var pages: ({
        wifi: { title: "Wi-Fi", tile: wifiTile, hasSwitch: true },
        network: { title: Translations.t.networkOptions, parent: "wifi" },
        band: { title: Translations.t.band, parent: "network" },
        hotspotBand: { title: Translations.t.band, parent: "hotspot" },
        share: { title: Translations.t.shareNetwork, parent: "network" },
        bluetooth: { title: "Bluetooth", tile: bluetoothTile, hasSwitch: true, options: "computer" },
        device: { title: Translations.t.deviceOptions, parent: "bluetooth" },
        pairing: { title: Translations.t.pairDevice, parent: "bluetooth" },
        computer: { title: Translations.t.thisComputer, parent: "bluetooth" },
        hotspot: { title: Translations.t.hotspot, tile: hotspotTile, hasSwitch: true, toggle: Hotspot.toggle },
        privateDns: { title: Translations.t.dns.name, tile: privateDnsTile, hasSwitch: true, toggle: PrivateDns.toggle },
        vpn: { title: "VPN", tile: vpnTile },
        virtualScreen: { title: Translations.t.virtualScreen, tile: virtualScreenTile, hasSwitch: true, toggle: VirtualScreen.toggle },
        airplane: { title: Translations.t.airplaneMode, tile: airplaneTile, hasSwitch: true, toggle: Airplane.toggle },
        nightLight: { title: Translations.t.nightLight, tile: nightLightTile, hasSwitch: true },
        keyboard: { title: Translations.t.keyboard, tile: keyboardTile },
        layouts: { title: Translations.t.addLayout, parent: "keyboard" },
        output: { title: Translations.t.sound, tile: outputTile },
        alerts: { title: Translations.t.alerts, parent: "output", hasSwitch: true, isOn: Settings.notificationSound, toggle: () => Settings.notificationSound = !Settings.notificationSound },
        input: { title: Translations.t.audioInput, tile: inputTile }
    })
    readonly property var current: pages[page] ?? {}
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connectedDevices: (adapter?.devices.values ?? []).filter(d => d.connected)

    // To go back to the window that was in use.
    signal closeRequested()
    function openPage(name, byKeyboard, newItem) {
        item = newItem ?? null;
        page = name;
        scroll.contentY = 0;
        if (byKeyboard) {
            header.focusBack();
        }
    }
    function back() {
        const byKeyboard = listPage.activeFocus;
        const { parent, tile } = current;
        if (parent) {
            openPage(parent, byKeyboard, item);
            return;
        }
        page = "";
        if (byKeyboard) {
            tile.focusDetails();
        }
    }
    // A forgotten or lost device leaves nothing to show.
    readonly property bool itemGone: page === "device" && !BluetoothDevices.paired.includes(item)
        || ["network", "share", "band"].includes(page) && !(item?.known && Wifi.networks.includes(item))
    onItemGoneChanged: {
        // Later: going back changes what this depends on.
        Qt.callLater(() => {
            if (itemGone) {
                back();
            }
        });
    }

    width: 320
    height: 464

    Column {
        visible: root.page === ""
        width: parent.width
        spacing: 8
        TileGrid {
            id: tiles
            width: parent.width
            QuickTile {
                id: wifiTile
                visible: Wifi.device !== null
                glyph: Wifi.glyph
                title: "Wi-Fi"
                status: !Wifi.isOn ? Translations.t.off : Wifi.isBusy ? Translations.t.connecting : Wifi.network?.name ?? Translations.t.notConnected
                active: Wifi.isOn
                isBusy: Wifi.isBusy
                hasDetails: true
                onToggled: Wifi.toggle()
                onExpanded: byKeyboard => root.openPage("wifi", byKeyboard)
            }
            QuickTile {
                visible: Mobile.available
                glyph: "mobile"
                title: Translations.t.mobileNetwork
                status: Mobile.status
                active: Mobile.isOn
                isBusy: Mobile.isBusy
                onToggled: Mobile.toggle()
            }
            QuickTile {
                id: bluetoothTile
                visible: root.adapter !== null
                glyph: "bluetooth"
                title: "Bluetooth"
                status: root.connectedDevices.map(d => d.name).join(", ") || (active ? Translations.t.on : Translations.t.off)
                active: root.adapter?.enabled ?? false
                isBusy: BluetoothDevices.isBusy
                hasDetails: true
                onToggled: BluetoothDevices.toggle()
                onExpanded: byKeyboard => root.openPage("bluetooth", byKeyboard)
            }
            QuickTile {
                glyph: active ? "bell-off" : "bell"
                title: Translations.t.doNotDisturb
                status: !active ? Translations.t.off : Notifications.quietFor === "always" ? Translations.t.on : Notifications.quietText
                active: Notifications.doNotDisturb
                onToggled: Notifications.setQuiet(!Notifications.doNotDisturb)
            }
            QuickTile {
                id: airplaneTile
                visible: Airplane.available
                glyph: "airplane"
                title: Translations.t.airplaneMode
                status: Airplane.keepsBluetooth ? Translations.t.airplaneKeepsBluetooth : active ? Translations.t.on : Translations.t.off
                active: Airplane.isOn
                isBusy: Airplane.isBusy
                hasDetails: true
                onToggled: Airplane.toggle()
                onExpanded: byKeyboard => root.openPage("airplane", byKeyboard)
            }
            QuickTile {
                id: privateDnsTile
                visible: PrivateDns.available
                glyph: "dns"
                title: Translations.t.dns.name
                status: PrivateDns.isBusy ? Translations.t.connecting : PrivateDns.status
                active: PrivateDns.isOn
                isBusy: PrivateDns.isBusy
                hasDetails: true
                onToggled: PrivateDns.toggle()
                onExpanded: byKeyboard => root.openPage("privateDns", byKeyboard)
            }
            QuickTile {
                id: vpnTile
                visible: Vpn.available
                glyph: "vpn"
                title: "VPN"
                status: active ? Vpn.connected.map(v => v.name).join(", ") : Vpn.usual ? Vpn.status(Vpn.usual) : ""
                active: Vpn.isOn
                isBusy: Vpn.isBusy
                hasDetails: true
                onToggled: {
                    const vpn = Vpn.connected[0] ?? Vpn.usual;
                    if (!active && Vpn.lacksLogin(vpn)) {
                        Menus.openVpn(vpn.uuid);
                    } else {
                        Vpn.toggle(vpn);
                    }
                }
                onExpanded: byKeyboard => root.openPage("vpn", byKeyboard)
            }
            QuickTile {
                id: nightLightTile
                visible: NightLight.available
                glyph: "moon"
                title: Translations.t.nightLight
                status: NightLight.failed ? Translations.t.nightLightFailed : active ? Translations.t.on : Translations.t.off
                active: NightLight.isOn
                hasDetails: true
                onToggled: NightLight.toggle()
                onExpanded: byKeyboard => root.openPage("nightLight", byKeyboard)
            }
            QuickTile {
                id: hotspotTile
                visible: Hotspot.available
                glyph: "hotspot"
                title: Translations.t.hotspot
                status: Hotspot.isBusy ? Translations.t.connecting : active ? Hotspot.name : Translations.t.off
                active: Hotspot.isOn
                isBusy: Hotspot.isBusy
                hasDetails: true
                // Not without warning when it takes the internet away.
                onToggled: Hotspot.cutsWifi ? root.openPage("hotspot", false) : Hotspot.toggle()
                onExpanded: byKeyboard => root.openPage("hotspot", byKeyboard)
            }
            QuickTile {
                id: virtualScreenTile
                glyph: "virtual-screen"
                title: Translations.t.virtualScreen
                status: !VirtualScreen.isInstalled ? Translations.t.notInstalled
                    : VirtualScreen.failed ? Translations.t.failed
                    : VirtualScreen.isBusy ? Translations.t.connecting
                    : VirtualScreen.viewers > 0 ? Translations.t.connected
                    : active ? Translations.t.waitingDevice : Translations.t.off
                active: VirtualScreen.isOn
                isBusy: VirtualScreen.isBusy
                hasDetails: true
                // With what is needed to connect at sight.
                onToggled: {
                    if (!active) {
                        root.openPage("virtualScreen", false);
                    }
                    VirtualScreen.toggle();
                }
                onExpanded: byKeyboard => root.openPage("virtualScreen", byKeyboard)
            }
            QuickTile {
                id: keyboardTile
                glyph: "keyboard"
                title: Translations.t.keyboard
                status: Keyboard.name(ScreenKeyboard.layout)
                hasDetails: true
                // The on-screen one. The layout is changed in the page, or in its own key there.
                active: ScreenKeyboard.isOpen
                onToggled: {
                    ScreenKeyboard.toggle();
                    if (ScreenKeyboard.isOpen) {
                        root.closeRequested();
                    }
                }
                onExpanded: byKeyboard => root.openPage("keyboard", byKeyboard)
            }
        }
        QuickSlider {
            visible: Brightness.available
            glyph: Brightness.isAutomatic ? "sun-auto" : "sun"
            title: Translations.t.brightness
            hasSwitch: LightSensor.available
            worksWhenOff: true
            active: Brightness.isAutomatic
            onToggled: Brightness.toggleAutomatic()
            value: Math.max(0, Brightness.value)
            onMoved: newValue => Brightness.setValue(newValue)
            // In a simulation, the wheel over the icon is the light.
            MouseArea {
                visible: LightSensor.preview !== null
                x: 7
                width: 42
                height: parent.height
                acceptedButtons: Qt.NoButton
                onWheel: event => LightSensor.simulateStep(event.angleDelta.y)
            }
        }
        AudioSlider {
            id: outputTile
            onExpanded: byKeyboard => root.openPage("output", byKeyboard)
        }
        AudioSlider {
            id: inputTile
            isInput: true
            onExpanded: byKeyboard => root.openPage("input", byKeyboard)
        }
    }
    FocusScope {
        id: listPage
        visible: root.page !== ""
        anchors.fill: parent
        PageHeader {
            id: header
            width: parent.width
            title: root.current.title ?? ""
            canGoBack: true
            hasOptions: root.current.options !== undefined && (root.current.tile?.active ?? false)
            hasSwitch: root.current.hasSwitch ?? false
            checked: root.current.isOn ?? root.current.tile?.active ?? false
            onBack: root.back()
            onOptionsRequested: root.openPage(root.current.options, listPage.activeFocus)
            onToggled: (root.current.toggle ?? root.current.tile.toggled)()
        }
        ScrollColumn {
            id: scroll
            y: 48
            width: parent.width
            maxHeight: parent.height - y
            WifiList {
                visible: root.page === "wifi"
                active: visible && root.open
                width: parent.width
                hasOptions: true
                onOptionsRequested: network => root.openPage("network", listPage.activeFocus, network)
            }
            AutoOffRow {
                visible: root.page === "wifi"
                width: parent.width
                key: "wifiAutoOff"
            }
            ItemPage {
                visible: root.page === "network"
                width: parent.width
                glyph: visible && root.item ? `wifi-${Wifi.level(root.item)}` : ""
                name: visible ? root.item?.name ?? "" : ""
                status: visible && root.item ? Wifi.status(root.item) : ""
                connected: visible && (root.item?.connected ?? false)
                onConnectionToggled: Wifi.toggleConnection(root.item)
                onForgotten: root.item.forget()
                ListRow {
                    visible: root.page === "network" && WifiBand.canChoose
                    width: parent.width
                    last: !shareRow.visible
                    title: Translations.t.band
                    status: WifiBand.current !== "" ? Translations.t.usingNow.arg(WifiBand.label(WifiBand.current)) : ""
                    endText: WifiBand.label(WifiBand.choice)
                    endGlyph: "chevron-right"
                    onClicked: root.openPage("band", listPage.activeFocus, root.item)
                }
                ListRow {
                    id: shareRow
                    first: !WifiBand.canChoose
                    visible: root.page === "network" && root.item !== null && (Wifi.isOpenNetwork(root.item) || Wifi.usesPassword(root.item))
                    width: parent.width
                    title: Translations.t.share
                    endGlyph: "chevron-right"
                    onClicked: root.openPage("share", listPage.activeFocus, root.item)
                }
            }
            BandList {
                visible: root.page === "band"
                width: parent.width
                choice: WifiBand.choice
                bands: [
                    { band: "", status: Translations.t.automaticBandAbout },
                    ...["bg", "a"].filter(b => b === WifiBand.choice || WifiBand.offered.some(o => o.band === b)).map(b => {
                        const point = WifiBand.offered.find(o => o.band === b);
                        return { band: b, status: !point ? Translations.t.outOfRange
                            : [point.isInUse ? Translations.t.inUseNow : "", Translations.t.signal.arg(point.signal)].filter(t => t).join(" · ") };
                    })
                ]
                message: WifiBand.isBusy ? Translations.t.connecting : WifiBand.failed ? Translations.t.bandFailed : Translations.t.bandAbout
                isWarning: WifiBand.failed && !WifiBand.isBusy
                onChosen: band => WifiBand.choose(band)
            }
            BandList {
                visible: root.page === "hotspotBand"
                width: parent.width
                choice: Hotspot.band
                bands: [{ band: "bg", status: Translations.t.reachesFurther }, { band: "a", status: Translations.t.fasterButCloser }]
                message: Hotspot.isBusy ? Translations.t.connecting : Hotspot.isOnOtherBand ? Translations.t.bandRefused
                    : Hotspot.isOn ? Translations.t.hotspotBandReconnects : ""
                isWarning: Hotspot.isOnOtherBand && !Hotspot.isBusy
                onChosen: band => Hotspot.setBand(band)
            }
            Binding {
                target: WifiBand
                property: "network"
                value: root.open && ["network", "band"].includes(root.page) ? root.item : null
            }
            WifiSharePage {
                visible: root.page === "share"
                width: parent.width
                network: root.page === "share" && root.open ? root.item : null
            }
            BluetoothList {
                visible: root.page === "bluetooth"
                width: parent.width
                hasOptions: true
                onOptionsRequested: device => root.openPage("device", listPage.activeFocus, device)
            }
            ListRow {
                visible: root.page === "bluetooth" && BluetoothDevices.isOn
                width: parent.width
                glyph: "plus"
                title: Translations.t.pairDevice
                onClicked: root.openPage("pairing", listPage.activeFocus)
            }
            ItemPage {
                readonly property var device: visible ? root.item : null
                visible: root.page === "device"
                width: parent.width
                glyph: device ? BluetoothDevices.glyph(device) : ""
                name: device?.name ?? ""
                status: device ? BluetoothDevices.status(device) : ""
                detail: device ? BluetoothDevices.battery(device) : ""
                detailColor: Theme.batteryColor(device?.battery ?? 1)
                connected: device?.connected ?? false
                onConnectionToggled: BluetoothDevices.toggleConnection(root.item)
                onForgotten: root.item.forget()
                ListRow {
                    width: parent.width
                    title: Translations.t.connectAutomatically
                    hasSwitch: true
                    checked: root.page === "device" && (root.item?.trusted ?? false)
                    onClicked: root.item.trusted = !checked
                }
            }
            BluetoothPairing {
                visible: root.page === "pairing"
                active: visible && root.open
                width: parent.width
                onPaired: root.back()
            }
            BluetoothComputer {
                visible: root.page === "computer"
                width: parent.width
            }
            PrivateDnsList {
                visible: root.page === "privateDns"
                width: parent.width
            }
            VpnList {
                visible: root.page === "vpn"
                width: parent.width
                hasOptions: true
                onOptionsRequested: uuid => Menus.openVpn(uuid)
            }
            ListRow {
                visible: root.page === "vpn"
                width: parent.width
                glyph: "gear"
                title: Translations.t.vpn.options
                endGlyph: "chevron-right"
                onClicked: Menus.openSettings("vpns")
            }
            AirplanePage {
                visible: root.page === "airplane"
                width: parent.width
            }
            NightLightPage {
                visible: root.page === "nightLight"
                width: parent.width
            }
            VirtualScreenPage {
                visible: root.page === "virtualScreen"
                width: parent.width
            }
            HotspotPage {
                visible: root.page === "hotspot"
                width: parent.width
                onBandRequested: root.openPage("hotspotBand", listPage.activeFocus)
            }
            Caption { visible: root.page === "keyboard"; text: Translations.t.layouts }
            KeyboardList {
                visible: root.page === "keyboard"
                width: parent.width
            }
            ListRow {
                visible: root.page === "keyboard"
                width: parent.width
                glyph: "plus"
                title: Translations.t.addLayout
                onClicked: root.openPage("layouts", listPage.activeFocus)
            }
            ScreenKeyboardOptions {
                visible: root.page === "keyboard"
                width: parent.width
            }
            KeyboardSearch {
                visible: root.page === "layouts"
                width: parent.width
                height: scroll.maxHeight
                onChosen: root.back()
            }
            SoundVolumes { visible: root.page === "output"; width: parent.width; onAlertsRequested: byKeyboard => root.openPage("alerts", byKeyboard) }
            AlertsPage { visible: root.page === "alerts"; width: parent.width }
            Loader {
                active: root.page === "output"
                visible: (item?.shown.length ?? 0) > 0
                width: parent.width
                sourceComponent: AppVolumes {}
            }
            Caption { visible: root.page === "output"; text: Translations.t.audioOutput }
            AudioList {
                visible: root.page === "output" || root.page === "input"
                isInput: root.page === "input"
                width: parent.width
            }
        }
    }
}
