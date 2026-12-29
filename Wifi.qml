pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Wi-Fi state and actions, shared by the bar and the launcher.
Singleton {
    id: root
    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    // The antenna can only do one of both.
    readonly property bool isUsedByHotspot: device?.mode === WifiDeviceMode.AccessPoint
    readonly property var network: isUsedByHotspot ? null
        : device?.networks.values.find(r => r.connected) ?? null
    readonly property bool isOn: Networking.wifiEnabled && Networking.wifiHardwareEnabled
    readonly property string glyph: !isOn ? "wifi-off" : network ? `wifi-${level(network)}` : "wifi-0"
    // By level, so the list does not jump on every small signal change.
    readonly property var networks: [...(device?.networks.values ?? [])].filter(r => r.name !== "" && !(isUsedByHotspot && r.name === Hotspot.name)).sort((a, b) =>
        b.connected - a.connected || b.known - a.known || level(b) - level(a) || a.name.localeCompare(b.name))
    // How many lists are on screen: networks are only scanned if there is one.
    property int openLists: 0
    // The network being connected to, in case the password fails.
    property var attempt: null
    // A password is about to be asked for: whatever is open should close.
    signal aboutToAskPassword()

    function level(r) {
        return r.signalStrength > 0.7 ? 3 : r.signalStrength > 0.45 ? 2 : r.signalStrength > 0.2 ? 1 : 0;
    }
    function isOpenNetwork(r) {
        return r.security === WifiSecurityType.Open || r.security === WifiSecurityType.Owe;
    }
    function usesPassword(r) {
        return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(r.security);
    }
    function status(r) {
        return r.state === ConnectionState.Connecting ? Translations.t.connecting
            : r.connected ? Translations.t.connected : r.known ? Translations.t.saved : "";
    }
    // What the code of a network says; phones understand it.
    function shareText(name, password) {
        const escape = text => text.replace(/[\\;,:"]/g, "\\$&");
        return password === "" ? `WIFI:T:nopass;S:${escape(name)};;` : `WIFI:T:WPA;S:${escape(name)};P:${escape(password)};;`;
    }
    function toggle() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
        if (Networking.wifiEnabled) {
            looking.restart();
        }
    }
    // Just turned on, it takes a few seconds to find a network.
    Timer { id: looking; interval: 6000 }
    readonly property bool isBusy: isOn && network === null && !isUsedByHotspot && (looking.running || device?.state === ConnectionState.Connecting)
    function askPassword(r, failed) {
        askDelay.network = r;
        askDelay.failed = failed;
        aboutToAskPassword();
        askDelay.restart();
    }
    function toggleConnection(r) {
        if (r.connected) {
            r.disconnect();
            return;
        }
        attempt = r;
        if (r.known || isOpenNetwork(r)) {
            r.connect();
        } else {
            askPassword(r, false);
        }
    }

    Binding {
        when: root.device !== null
        target: root.device
        property: "scannerEnabled"
        value: root.openLists > 0 && root.isOn && !root.isUsedByHotspot
    }
    Connections {
        target: root.attempt
        function onConnectionFailed() {
            if (root.usesPassword(root.attempt)) {
                root.askPassword(root.attempt, true);
            }
        }
        function onConnectedChanged() {
            if (root.attempt.connected) {
                root.attempt = null;
            }
        }
    }
    // The launcher must release the keyboard before this window requests it.
    Timer {
        id: askDelay
        property var network: null
        property bool failed: false
        interval: 100
        onTriggered: passwordWindow.ask(network, failed)
    }
    WifiPassword {
        id: passwordWindow
        onAccepted: (network, password) => network.connectWithPsk(password)
    }
}
