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
    // What NetworkManager keeps about it, usually in a single profile. Not the hotspot, which can have the same name.
    readonly property var profiles: [...(network?.nmSettings ?? [])].filter(p => p.read()["802-11-wireless"]?.mode !== "ap")
    property string choice: ""
    // Each one is { band, signal, isInUse }, with the signal from 0 to 100.
    property var offered: []
    readonly property string current: offered.find(o => o.isInUse)?.band ?? ""
    readonly property bool canChoose: choice !== "" || offered.filter(o => o.band !== "6GHz").length > 1
    property bool failed: false
    // The change under way: { network, profiles, band, before, step... }, with step being "saving", "leaving" or "joining".
    property var change: null
    readonly property bool isBusy: change !== null

    function label(band) {
        return ({ bg: "2.4 GHz", a: "5 GHz", "6GHz": "6 GHz" })[band] ?? Translations.t.automatic;
    }
    function bandOf(profile) {
        return profile.read()["802-11-wireless"]?.band ?? "";
    }
    function choose(band) {
        if (isBusy || band === choice || profiles.length === 0) {
            return;
        }
        failed = false;
        save({ network, profiles, band, before: choice, isUndoing: false });
    }
    function save(next) {
        change = Object.assign(next, { step: "saving", rejoins: next.isUndoing || next.network.connected });
        limit.restart();
        next.profiles.forEach(p => p.write({ "802-11-wireless": { band: next.band || null, channel: null } }));
        advance();
    }
    // Each step waits for NetworkManager to tell that the one before is done.
    function advance() {
        if (!change) {
            return;
        }
        const { network, profiles, band, step, rejoins } = change;
        if (step === "saving" && profiles.every(p => bandOf(p) === band)) {
            if (!rejoins) {
                finish();
            } else if (network.connected) {
                // In use, it applies on connecting again.
                change.step = "leaving";
                network.disconnect();
            } else {
                join();
            }
        } else if (step === "leaving" && !network.connected && !network.stateChanging) {
            join();
        } else if (step === "joining" && network.connected) {
            finish();
        } else if (step === "joining" && network.stateChanging) {
            change.hasStarted = true;
        } else if (step === "joining" && change.hasStarted) {
            // It stopped trying.
            giveUp();
        }
    }
    function join() {
        change.step = "joining";
        change.hasStarted = false;
        limit.restart();
        change.network.connect();
    }
    // Back to the band of before, which did work.
    function giveUp() {
        const { network, profiles, before, step, isUndoing } = change;
        failed = true;
        if (isUndoing || step === "saving") {
            finish();
        } else {
            save({ network, profiles, band: before, before, isUndoing: true });
        }
    }
    function finish() {
        limit.stop();
        change = null;
        read();
    }
    Timer { id: limit; interval: 30000; onTriggered: root.giveUp() }
    Connections {
        target: root.change?.network ?? null
        function onConnectedChanged() { root.advance(); }
        function onStateChangingChanged() { root.advance(); }
    }
    Instantiator {
        model: root.change?.profiles ?? root.profiles
        Connections {
            required property var modelData
            target: modelData
            function onSettingsChanged() {
                root.readChoice();
                root.advance();
            }
        }
    }

    function readChoice() {
        // Not the ones in between.
        if (!isBusy) {
            choice = profiles.length > 0 ? bandOf(profiles[0]) : "";
        }
    }
    onProfilesChanged: readChoice()
    function read() {
        readChoice();
        reader.running = false;
        reader.running = network !== null;
    }
    function parse(text) {
        const found = [];
        for (const point of text.split("\n")) {
            const [use, frequency, signal, ...name] = point.split(":");
            if (name.join(":") !== network.name) {
                continue;
            }
            const band = parseInt(frequency) < 3000 ? "bg" : parseInt(frequency) < 5925 ? "a" : "6GHz";
            const old = found.find(o => o.band === band);
            if (!old) {
                found.push({ band, signal: Number(signal), isInUse: use === "*" });
            } else {
                old.signal = Math.max(old.signal, Number(signal));
                old.isInUse = old.isInUse || use === "*";
            }
        }
        const order = ["bg", "a", "6GHz"];
        offered = found.sort((a, b) => order.indexOf(a.band) - order.indexOf(b.band));
    }

    onNetworkChanged: {
        offered = [];
        failed = false;
        read();
    }
    // Quickshell knows the networks, but not the points of each one.
    Process {
        id: reader
        command: ["nmcli", "-t", "-e", "no", "-f", "IN-USE,FREQ,SIGNAL,SSID", "device", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.network && text !== "") {
                    root.parse(text);
                }
            }
        }
    }
    // The signal changes, and so does the band in use when it is free to.
    Timer { interval: 5000; repeat: true; running: root.network !== null && !root.isBusy; onTriggered: root.read() }
}
