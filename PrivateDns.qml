pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Who tells the addresses of the Internet to the computer: each network, or always the same one and encrypted. private-dns.py changes it.
Singleton {
    id: root
    property bool available: false
    // It can be changed without the password.
    property bool isFree: false
    // The one in use: empty for the ones of each network, "automatic", or its name.
    property string server: ""
    // The one chosen, that may be waiting for the VPN to end.
    readonly property string chosen: Settings.pausedPrivateDns || server
    readonly property bool isOn: chosen !== ""
    readonly property bool isPaused: Settings.pausedPrivateDns !== ""
    readonly property var modes: [
        { server: "", name: Translations.t.off, about: "" },
        { server: "automatic", name: Translations.t.dns.automatic, about: Translations.t.dns.automaticAbout },
        { server: "one.one.one.one", name: "Cloudflare", about: Translations.t.dns.fast },
        { server: "dns.quad9.net", name: "Quad9", about: Translations.t.dns.malware },
        { server: "dns.adguard-dns.com", name: "AdGuard", about: Translations.t.dns.noAds }
    ]
    readonly property string name: modes.find(m => m.server === chosen)?.name ?? chosen
    readonly property string status: isPaused ? Translations.t.dns.paused : name
    readonly property alias isBusy: changer.running
    // What went wrong the last time.
    property string problem: ""

    function toggle() {
        choose(isOn ? "" : Settings.lastPrivateDns);
    }
    function choose(newServer) {
        if (changer.running || newServer === chosen) {
            return;
        }
        problem = "";
        if (isPaused) {
            // It is not in use now: only which one comes back changes.
            Settings.pausedPrivateDns = newServer;
            if (newServer !== "") {
                Settings.lastPrivateDns = newServer;
            }
            return;
        }
        run([newServer], newServer);
    }
    function run(options, newServer) {
        changer.wanted = newServer;
        changer.command = [Quickshell.shellPath("private-dns.py"), "set", ...options];
        changer.running = true;
    }
    // Some VPNs have names of their own, which another server does not know. Not where it would ask for the password at each step.
    readonly property bool mustRest: Settings.privateDnsRestsWithVpn && Vpn.isOn
    onMustRestChanged: Qt.callLater(sync)
    function sync() {
        if (!isFree || !Vpn.isRead || changer.running) {
            return;
        }
        if (mustRest && server !== "") {
            Settings.pausedPrivateDns = server;
            run([""], "");
        } else if (!mustRest && isPaused) {
            // It already answered once, and the network may still be settling.
            run(["--sure", Settings.pausedPrivateDns], Settings.pausedPrivateDns);
        }
    }
    Connections {
        target: Vpn
        function onIsReadChanged() {
            root.sync();
        }
    }
    function read() {
        reader.running = true;
    }
    Component.onCompleted: read()
    Process {
        id: reader
        command: [Quickshell.shellPath("private-dns.py"), "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") {
                    const found = JSON.parse(text);
                    root.available = found.available;
                    root.isFree = found.isFree;
                    root.server = found.server;
                    root.sync();
                }
            }
        }
    }
    Process {
        id: changer
        property string wanted: ""
        onExited: code => {
            if (code === 0) {
                root.server = wanted;
                if (wanted !== "") {
                    Settings.lastPrivateDns = wanted;
                    Settings.pausedPrivateDns = "";
                }
            }
            // Without the password there is nothing to tell.
            root.problem = code === 0 || code === 126 || code === 127 ? "" : code === 3 ? Translations.t.dns.notFound : Translations.t.dns.noAnswer;
            // The VPN may have changed meanwhile.
            if (code === 0) {
                Qt.callLater(root.sync);
            }
        }
    }
}
