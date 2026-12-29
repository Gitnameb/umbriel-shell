pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Mobile network of a laptop with a SIM card, as NetworkManager tells it. Computers without a modem have nothing to show.
Singleton {
    id: root
    property var real: ({ available: false, isOn: false, isConnected: false, isBusy: false, name: "" })
    // One that is not real, to see it in a computer without a modem: qs -p ~/shell ipc call mobile preview, or stop
    property var preview: null
    readonly property var network: preview ?? real
    readonly property bool available: network.available
    readonly property bool isOn: available && network.isOn
    readonly property bool isConnected: isOn && network.isConnected
    readonly property bool isBusy: isOn && network.isBusy
    readonly property string name: network.name
    readonly property string status: !isOn ? Translations.t.off : isBusy ? Translations.t.connecting : isConnected ? name || Translations.t.connected : Translations.t.notConnected

    function simulate(isOn) {
        preview = { available: true, isOn: isOn, isConnected: false, isBusy: isOn, name: "Movistar" };
        connecting.restart();
    }
    Timer {
        id: connecting
        interval: 4000
        onTriggered: {
            if (root.preview) {
                root.preview = Object.assign({}, root.preview, { isConnected: root.preview.isOn, isBusy: false });
            }
        }
    }
    function set(on) {
        if (preview) {
            simulate(on);
        } else if (available) {
            Quickshell.execDetached(["nmcli", "radio", "wwan", on ? "on" : "off"]);
            real = Object.assign({}, real, { isOn: on });
        }
    }
    function toggle() {
        set(!isOn);
    }

    // Also for a modem that was not there at the start: nothing watches for it.
    function refresh() {
        settle.restart();
    }
    Timer { id: settle; interval: 300; running: true; onTriggered: state.running = true }
    Process {
        id: state
        command: ["env", "LC_ALL=C.UTF-8", "sh", "-c", "nmcli -g WWAN-HW,WWAN radio && nmcli -g TYPE,STATE,CONNECTION device"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [radio, ...devices] = text.trim().split("\n");
                const [hardware, isOn] = radio.split(":");
                const modem = devices.map(line => line.split(":")).find(([type]) => type === "gsm" || type === "cdma");
                root.real = {
                    available: modem !== undefined || hardware === "enabled" || hardware === "disabled",
                    isOn: hardware !== "disabled" && isOn === "enabled",
                    isConnected: modem?.[1] === "connected",
                    isBusy: modem?.[1].startsWith("connecting") ?? false,
                    // A ":" in the name comes with a "\" before.
                    name: (modem?.slice(2).join(":") ?? "").replace(/\\(.)/g, "$1")
                };
            }
        }
    }
    Process {
        running: root.real.available
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
    }
}
