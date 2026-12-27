pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Bands of a saved network: which ones it has in range, and the one it has to use. They are named as NetworkManager does:
// "bg" and "a", or empty for any. It cannot be told to only use 6 GHz.
Singleton {
    id: root
    // The one on screen; null without any.
    property var network: null
    property string choice: ""
    // Each one is { band, signal, isInUse }, with the signal from 0 to 100.
    property var offered: []
    readonly property string current: offered.find(o => o.isInUse)?.band ?? ""
    readonly property bool canChoose: choice !== "" || offered.filter(o => o.band !== "6GHz").length > 1
    property bool isBusy: false
    property bool failed: false

    function label(band) {
        return ({ bg: "2.4 GHz", a: "5 GHz", "6GHz": "6 GHz" })[band] ?? Translations.t.automatic;
    }
    function choose(band) {
        if (isBusy || band === choice) {
            return;
        }
        failed = false;
        isBusy = true;
        setter.command = [Quickshell.shellPath("wifi-network.sh"), "set-band", network.name, band];
        setter.running = true;
    }
    function read() {
        reader.running = false;
        if (network) {
            reader.command = [Quickshell.shellPath("wifi-network.sh"), "bands", network.name];
            reader.running = true;
        }
    }
    function parse(text) {
        const [band, ...points] = text.replace(/\n$/, "").split("\n");
        const found = [];
        for (const point of points.filter(p => p)) {
            const [use, frequency, signal] = point.split(":");
            const name = parseInt(frequency) < 3000 ? "bg" : parseInt(frequency) < 5925 ? "a" : "6GHz";
            const old = found.find(o => o.band === name);
            if (!old) {
                found.push({ band: name, signal: Number(signal), isInUse: use === "*" });
            } else {
                old.signal = Math.max(old.signal, Number(signal));
                old.isInUse = old.isInUse || use === "*";
            }
        }
        choice = band;
        const order = ["bg", "a", "6GHz"];
        offered = found.sort((a, b) => order.indexOf(a.band) - order.indexOf(b.band));
    }

    onNetworkChanged: {
        choice = "";
        offered = [];
        failed = false;
        read();
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.network && text !== "") {
                    root.parse(text);
                }
            }
        }
    }
    Process {
        id: setter
        stderr: SplitParser { onRead: line => console.warn("WifiBand:", line) }
        onExited: code => {
            root.isBusy = false;
            root.failed = code !== 0;
            root.read();
        }
    }
    // The signal changes, and so does the band in use when it is free to.
    Timer { interval: 5000; repeat: true; running: root.network !== null && !root.isBusy; onTriggered: root.read() }
}
