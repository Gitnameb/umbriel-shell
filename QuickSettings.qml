import QtQuick
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Quick settings: tiles, brightness and sound. Wi-Fi and Bluetooth tiles open the list of networks or devices.
Item {
    id: root
    property bool open: false
    // "", "wifi" or "bluetooth"
    property string page: ""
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
        const tile = page === "wifi" ? wifiTile : bluetoothTile;
        const byKeyboard = listPage.activeFocus;
        page = "";
        if (byKeyboard) {
            tile.focusDetails();
        }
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
        Column {
            width: parent.width
            QuickSlider {
                visible: Brightness.available
                glyph: "sun"
                value: Math.max(0, Brightness.value)
                onMoved: newValue => Brightness.setValue(newValue)
            }
            Repeater {
                model: [
                    { node: Pipewire.defaultAudioSink, glyph: "volume-2", muted: "volume-off" },
                    { node: Pipewire.defaultAudioSource, glyph: "microphone", muted: "microphone-off" }
                ]
                QuickSlider {
                    required property var modelData
                    readonly property var audio: modelData.node?.audio ?? null
                    PwObjectTracker { objects: [modelData.node] }
                    visible: audio !== null
                    dimmed: audio?.muted ?? false
                    glyph: dimmed ? modelData.muted : modelData.glyph
                    value: Math.min(1, audio?.volume ?? 0)
                    onMoved: newValue => audio.volume = newValue
                    onIconClicked: audio.muted = !audio.muted
                }
            }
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
            text: root.page === "wifi" ? "Wi-Fi" : "Bluetooth"
            onClicked: root.back()
        }
        WifiList {
            y: 36
            visible: root.page === "wifi"
            active: visible && root.open
            contentWidth: root.width
            maxListHeight: 350
        }
        BluetoothList {
            y: 36
            visible: root.page === "bluetooth"
            active: visible && root.open
            contentWidth: root.width
            maxListHeight: 320
        }
    }
}
