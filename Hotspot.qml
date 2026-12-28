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
    // It arrives after the device itself, so the programs that need it wait for it.
    readonly property string deviceName: device?.name ?? ""
    onDeviceNameChanged: {
        available = false;
        if (deviceName !== "") {
            abilities.exec(["nmcli", "-g", "WIFI-PROPERTIES.AP,WIFI-PROPERTIES.5GHZ", "device", "show", deviceName]);
        }
    }
    readonly property string sharingDevice: isOn ? deviceName : ""
    onSharingDeviceChanged: {
        if (sharingDevice !== "") {
            counter.exec(["python3", Quickshell.shellPath("hotspot-clients.py"), sharingDevice]);
        } else {
            counter.running = false;
        }
    }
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
        run([Quickshell.shellPath("hotspot.sh"), profile, device.name, newName, Settings.hotspotBand, `${turnOn || isOn}`],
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
        id: counter
        stdout: SplitParser { onRead: line => root.clients = JSON.parse(line) }
        stderr: SplitParser { onRead: line => console.warn("hotspot-clients:", line) }
        onExited: root.clients = null
    }
    Process {
        id: abilities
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
