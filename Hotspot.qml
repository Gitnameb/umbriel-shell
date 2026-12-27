pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Shares the connection of this computer over Wi-Fi, with a NetworkManager profile of its own. The password is only kept
// there.
Singleton {
    id: root
    readonly property string profile: "shell-hotspot"
    readonly property var device: Wifi.device
    property bool available: false
    readonly property bool isOn: Wifi.isUsedByHotspot
    property bool isBusy: false
    property bool failed: false
    property bool has5GHz: false
    // The chosen band was refused, and it uses 2.4 GHz.
    property bool isBandRefused: false
    readonly property bool isOnOtherBand: isOn && isBandRefused
    readonly property string band: isOnOtherBand ? "bg" : Settings.hotspotBand
    property bool isSaved: false
    property string name: Distro.hostName
    property string password: ""
    // Each one is { mac, ip, name }; null until they are known.
    property var clients: null
    readonly property int clientCount: clients?.length ?? 0
    readonly property bool isUnused: isOn && clients !== null && clients.length === 0
    readonly property bool hasCable: Wired.hasCable || Wired.hasPhone
    // The same antenna cannot do both things.
    readonly property bool cutsWifi: !isOn && Wifi.network !== null

    function toggle() {
        if (isBusy) {
            return;
        }
        failed = false;
        isBusy = true;
        if (isOn) {
            run(["nmcli", "connection", "down", profile]);
        } else {
            save(name, password, true);
        }
    }
    // The password goes through the input: anyone can read the arguments of a program.
    function save(newName, newPassword, turnOn) {
        isBandRefused = false;
        name = newName;
        password = newPassword;
        const settings = ["802-11-wireless.ssid", newName, "802-11-wireless.mode", "ap", "802-11-wireless.band", Settings.hotspotBand,
            "ipv4.method", "shared", "ipv6.method", "ignore", "802-11-wireless-security.key-mgmt", "wpa-psk",
            "802-11-wireless-security.proto", "rsn", "802-11-wireless-security.pairwise", "ccmp",
            "802-11-wireless-security.group", "ccmp", "802-11-wireless-security.pmf", "disable"];
        const script = `
            profile=$1 device=$2 turn_on=$3; shift 3
            nmcli -g connection.id connection show "$profile" >/dev/null 2>&1 ||
                nmcli connection add type wifi con-name "$profile" ifname "$device" autoconnect no ssid "$2" >/dev/null || exit
            nmcli connection modify "$profile" "$@" 802-11-wireless-security.psk 00000000 || exit
            nmcli connection edit "$profile" >/dev/null || exit
            [ "$turn_on" = true ] || exit 0
            if [ "$(nmcli radio wifi)" = disabled ]; then nmcli radio wifi on; sleep 3; fi
            nmcli --wait 20 connection up "$profile" >/dev/null && exit
            [ "$(nmcli -g 802-11-wireless.band connection show "$profile")" = a ] || exit 1
            # Many cards only let 5 GHz be shared in some places or moments.
            nmcli connection modify "$profile" 802-11-wireless.band bg
            nmcli --wait 20 connection up "$profile" >/dev/null && echo refused`;
        run(["sh", "-c", script, "sh", profile, device.name, `${turnOn || isOn}`, ...settings],
            `set 802-11-wireless-security.psk ${newPassword}\nsave\nquit\n`);
    }
    function setBand(band) {
        if (isBusy || band === root.band) {
            return;
        }
        Settings.hotspotBand = band;
        failed = false;
        isBusy = isOn;
        save(name, password, false);
    }
    function run(command, input) {
        runner.input = input ?? "";
        runner.stdinEnabled = true;
        runner.command = command;
        runner.running = true;
    }

    Process {
        id: runner
        property string input: ""
        stdout: SplitParser {
            onRead: line => {
                if (line === "refused") {
                    root.isBandRefused = true;
                }
            }
        }
        stderr: SplitParser { onRead: line => console.warn("Hotspot:", line) }
        onStarted: {
            write(input);
            // Closes it.
            stdinEnabled = false;
        }
        onExited: code => {
            root.isBusy = false;
            root.failed = code !== 0;
            root.isSaved = root.isSaved || code === 0;
        }
    }
    Process {
        running: root.isOn
        command: ["python3", Quickshell.shellPath("hotspot-clients.py"), root.device?.name ?? ""]
        stdout: SplitParser { onRead: line => root.clients = JSON.parse(line) }
        stderr: SplitParser { onRead: line => console.warn("hotspot-clients:", line) }
        onExited: root.clients = null
    }
    Process {
        running: root.device !== null
        command: ["nmcli", "-g", "WIFI-PROPERTIES.AP,WIFI-PROPERTIES.5GHZ", "device", "show", root.device?.name ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const [sharing, fast] = text.trim().split("\n");
                root.available = sharing === "yes";
                root.has5GHz = fast === "yes";
            }
        }
    }
    Process {
        running: true
        command: ["nmcli", "-e", "no", "-s", "-g", "802-11-wireless.ssid,802-11-wireless.band,802-11-wireless-security.psk", "connection", "show", root.profile]
        stdout: StdioCollector {
            onStreamFinished: {
                const [name, band, password] = text.split("\n");
                if (password) {
                    root.name = name;
                    root.password = password;
                    root.isSaved = true;
                    root.isBandRefused = band === "bg" && Settings.hotspotBand === "a";
                } else {
                    // Random, from the system.
                    root.password = random.text().replace(/-/g, "").slice(0, 12);
                }
            }
        }
    }
    FileView { id: random; path: "/proc/sys/kernel/random/uuid"; blockLoading: true }
}
