pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The VPNs of NetworkManager, which connects them. vpn.py reads and changes them.
Singleton {
    id: root
    // { uuid, name, kind, state, needsLogin, user, hasPassword }
    property var all: []
    // Until then, none does not mean that there is none.
    property bool isRead: false
    readonly property bool available: all.length > 0
    readonly property var connected: all.filter(v => v.state === "connected")
    readonly property bool isOn: connected.length > 0
    readonly property bool isBusy: switching.running || all.some(v => v.state === "connecting")
    // The one that could not connect the last time.
    property string failed: ""
    // It could not be added.
    property bool addFailed: false
    // The one of the tile: the last one used, or the first.
    readonly property var usual: all.find(v => v.uuid === Settings.lastVpn) ?? all[0] ?? null

    function find(uuid) {
        return all.find(v => v.uuid === uuid) ?? null;
    }
    function kindName(vpn) {
        return ({ wireguard: "WireGuard", openvpn: "OpenVPN" })[vpn?.kind] ?? vpn?.kind ?? "";
    }
    function lacksLogin(vpn) {
        return vpn.needsLogin && !vpn.hasPassword;
    }
    function status(vpn) {
        return switching.running && switching.uuid === vpn.uuid || vpn.state === "connecting" ? Translations.t.connecting
            : vpn.state === "connected" ? Translations.t.connected
            : failed === vpn.uuid ? Translations.t.vpn.failed
            : lacksLogin(vpn) ? Translations.t.vpn.lacksLogin : Translations.t.off;
    }
    function toggle(vpn) {
        if (switching.running) {
            // A second click gives up.
            switching.running = false;
            Quickshell.execDetached(["nmcli", "connection", "down", switching.uuid]);
            return;
        }
        failed = "";
        const isUp = vpn.state !== "off";
        if (!isUp) {
            Settings.lastVpn = vpn.uuid;
        }
        switching.uuid = vpn.uuid;
        switching.command = ["nmcli", "--wait", "45", "connection", isUp ? "down" : "up", "uuid", vpn.uuid];
        switching.running = true;
    }
    function remove(vpn) {
        Quickshell.execDetached(["nmcli", "connection", "delete", "uuid", vpn.uuid]);
        all = all.filter(v => v !== vpn);
        settle.restart();
    }
    // The dialog would be left behind the launcher.
    signal aboutToAsk()
    function askFile() {
        if (!choosing.running) {
            addFailed = false;
            choosing.running = true;
            aboutToAsk();
        }
    }
    function add(file) {
        addFailed = false;
        adding.command = [Quickshell.shellPath("vpn.py"), "add", file];
        adding.running = true;
    }
    function login(vpn, user, password) {
        failed = "";
        saving.text = JSON.stringify({ user, password });
        saving.command = [Quickshell.shellPath("vpn.py"), "login", vpn.uuid];
        saving.running = true;
    }
    // Also for one that was added elsewhere: with none, nothing watches for it.
    function refresh() {
        settle.restart();
    }

    Timer { id: settle; interval: 300; running: true; onTriggered: reader.running = true }
    Process {
        id: reader
        command: [Quickshell.shellPath("vpn.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") {
                    root.all = JSON.parse(text);
                    root.isRead = true;
                }
            }
        }
    }
    Process {
        running: root.available
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
    }
    Process {
        id: switching
        property string uuid: ""
        onExited: code => {
            root.failed = code !== 0 && command.includes("up") ? uuid : "";
            settle.restart();
        }
    }
    Process {
        id: choosing
        command: ["python3", Quickshell.shellPath("choose-folder.py"), "--file", Translations.t.vpn.add]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    root.add(text.replace(/\n$/, ""));
                }
                Menus.openSettings("vpns");
            }
        }
    }
    Process {
        id: adding
        onExited: code => {
            root.addFailed = code !== 0;
            settle.restart();
        }
    }
    Process {
        id: saving
        property string text: ""
        stdinEnabled: true
        onStarted: {
            write(text);
            text = "";
            stdinEnabled = false;
        }
        onExited: {
            stdinEnabled = true;
            settle.restart();
        }
    }
}
