import QtQuick
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Quick settings: tiles, brightness and sound. Some of them open a page with a list of networks or devices.
Item {
    id: root
    property bool open: false
    // Key of the open page; empty for the tiles.
    property string page: ""
    readonly property var pages: ({
        wifi: { tile: wifiTile, title: "Wi-Fi", hasSwitch: true },
        bluetooth: { tile: bluetoothTile, title: "Bluetooth", hasSwitch: true },
        output: { tile: outputTile, title: Translations.t.audioOutput },
        input: { tile: inputTile, title: Translations.t.audioInput }
    })
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connectedDevices: (adapter?.devices.values ?? []).filter(d => d.connected)
    // In the same order as Translations.t.powerProfiles.
    readonly property var profiles: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]

    function openPage(name, byKeyboard) {
        page = name;
        if (byKeyboard) {
            backButton.forceActiveFocus();
        }
    }
    function back() {
        const tile = pages[page].tile;
        const byKeyboard = listPage.activeFocus;
        page = "";
        if (byKeyboard) {
            tile.focusDetails();
        }
    }

    // Named after the device, and the icon mutes it.
    component AudioSlider: QuickSlider {
        required property var node
        readonly property var audio: node?.audio ?? null
        PwObjectTracker { objects: [node] }
        visible: audio !== null
        title: node?.description || node?.nickname || ""
        hasSwitch: true
        active: !(audio?.muted ?? false)
        hasDetails: true
        value: Math.min(1, audio?.volume ?? 0)
        onMoved: newValue => audio.volume = newValue
        onToggled: audio.muted = !audio.muted
    }

    width: 320
    height: 440

    Column {
        visible: root.page === ""
        width: parent.width
        spacing: 8
        Grid {
            columns: 2
            spacing: 8
            QuickTile {
                id: wifiTile
                visible: Wifi.device !== null
                glyph: Wifi.glyph
                title: "Wi-Fi"
                status: !Wifi.isOn ? Translations.t.off : Wifi.network?.name ?? Translations.t.notConnected
                active: Wifi.isOn
                hasDetails: true
                onToggled: Wifi.toggle()
                onExpanded: byKeyboard => root.openPage("wifi", byKeyboard)
            }
            QuickTile {
                id: bluetoothTile
                visible: root.adapter !== null
                glyph: "bluetooth"
                title: "Bluetooth"
                status: root.connectedDevices.map(d => d.name).join(", ") || (active ? Translations.t.on : Translations.t.off)
                active: root.adapter?.enabled ?? false
                hasDetails: true
                onToggled: root.adapter.enabled = !active
                onExpanded: byKeyboard => root.openPage("bluetooth", byKeyboard)
            }
            QuickTile {
                glyph: active ? "bell-off" : "bell"
                title: Translations.t.doNotDisturb
                status: active ? Translations.t.on : Translations.t.off
                active: Notifications.doNotDisturb
                onToggled: Notifications.doNotDisturb = !Notifications.doNotDisturb
            }
            QuickTile {
                readonly property int current: root.profiles.indexOf(PowerProfiles.profile)
                glyph: "bolt"
                title: Translations.t.powerMode
                status: Translations.t.powerProfiles[current] ?? ""
                active: PowerProfiles.profile !== PowerProfile.Balanced
                onToggled: PowerProfiles.profile = root.profiles[(current + 1) % (PowerProfiles.hasPerformanceProfile ? 3 : 2)]
            }
        }
        QuickSlider {
            visible: Brightness.available
            glyph: "sun"
            title: Translations.t.brightness
            value: Math.max(0, Brightness.value)
            onMoved: newValue => Brightness.setValue(newValue)
        }
        AudioSlider {
            id: outputTile
            node: Pipewire.defaultAudioSink
            glyph: active ? "volume-2" : "volume-off"
            onExpanded: byKeyboard => root.openPage("output", byKeyboard)
        }
        AudioSlider {
            id: inputTile
            // Without a microphone the default source is what an output plays.
            node: Pipewire.defaultAudioSource?.isSink ? null : Pipewire.defaultAudioSource
            glyph: active ? "microphone" : "microphone-off"
            onExpanded: byKeyboard => root.openPage("input", byKeyboard)
        }
    }
    FocusScope {
        id: listPage
        visible: root.page !== ""
        anchors.fill: parent
        ShellButton {
            id: backButton
            focusable: true
            glyph: "chevron-left"
            text: root.pages[root.page]?.title ?? ""
            onClicked: root.back()
        }
        ToggleSwitch {
            readonly property var tile: root.pages[root.page]?.tile ?? null
            visible: root.pages[root.page]?.hasSwitch ?? false
            anchors { right: parent.right; rightMargin: 8; verticalCenter: backButton.verticalCenter }
            checked: tile?.active ?? false
            onToggled: tile.toggled()
        }
        WifiList {
            y: 36
            visible: root.page === "wifi"
            active: visible && root.open
            contentWidth: root.width
            maxListHeight: 390
            showHeader: false
        }
        BluetoothList {
            y: 36
            visible: root.page === "bluetooth"
            active: visible && root.open
            contentWidth: root.width
            maxListHeight: 230
            showHeader: false
            BluetoothComputer {
                visible: parent.isOn
                width: parent.width
            }
        }
        AudioList {
            y: 36
            visible: root.page === "output" || root.page === "input"
            isInput: root.page === "input"
            width: root.width
            height: Math.min(implicitHeight, 390)
        }
    }
}
