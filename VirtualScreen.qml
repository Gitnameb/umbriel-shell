pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// A screen that only exists in Umbriel, seen and touched from a phone or a tablet through wayvnc. While it is on, whoever
// has the password can use it; everything goes encrypted.
Singleton {
    id: root
    readonly property string output: Umbriel.virtualOutput
    readonly property int port: 5900
    readonly property string user: "screen"
    readonly property string folder: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/umbriel-edit/virtual-screen`
    readonly property string controlSocket: `${Quickshell.env("XDG_RUNTIME_DIR")}/shell-virtual-screen-${Quickshell.env("WAYLAND_DISPLAY")}`
    property bool isInstalled: false
    readonly property bool isOn: Quickshell.screens.some(s => s.name === output)
    property bool isBusy: false
    property bool failed: false
    // How many devices are looking at it.
    property int viewers: 0

    property string password: ""
    property var addresses: []
    readonly property string address: addresses[0] ?? ""
    // As described in RFC 7869, for the applications that open it.
    readonly property string link: `vnc://${address}:${port}?ConnectionName=${encodeURIComponent(Distro.hostName)}&VncUsername=${user}&VncPassword=${password}`

    readonly property var usualSizes: ["1280x720", "1280x800", "1600x900", "1920x1080"]
    readonly property var savedSizes: Settings.virtualScreenSizes
    readonly property var sizes: [...usualSizes, ...savedSizes]
    readonly property string size: Settings.virtualScreenSize
    readonly property bool isOnLeft: Settings.virtualScreenOnLeft
    readonly property real scale: UmbrielSettings.chosen[`output."${output}".scale`] ?? 1

    // "1920x864" from what someone types, such as "1920 × 864"; empty when it is not a size.
    function parseSize(text) {
        const [, width, height] = text.match(/^\s*(\d+)\s*[x×*]\s*(\d+)\s*$/i) ?? [];
        const fits = side => side >= 320 && side <= 4096;
        return fits(width) && fits(height) ? `${Number(width)}x${Number(height)}` : "";
    }
    // The shape of a size as screens are sold, such as "16:9" or "19.5:9". Few of them are exact: 1366x768 is 16:9 too.
    function ratio(size) {
        const [width, height] = size.split("x").map(Number);
        const shape = Math.max(width, height) / Math.min(width, height);
        const known = [["1:1", 1], ["5:4", 5 / 4], ["4:3", 4 / 3], ["3:2", 3 / 2], ["16:10", 16 / 10], ["5:3", 5 / 3], ["16:9", 16 / 9], ["18:9", 2], ["18.5:9", 18.5 / 9],
            ["19:9", 19 / 9], ["19.5:9", 19.5 / 9], ["20:9", 20 / 9], ["21:9", 64 / 27], ["32:9", 32 / 9]];
        const off = pair => Math.abs(shape / pair[1] - 1);
        const nearest = known.reduce((best, pair) => off(pair) < off(best) ? pair : best);
        const name = off(nearest) < 0.012 ? nearest[0] : `${Number(shape.toFixed(2))}:1`;
        return width >= height ? name : name.split(":").reverse().join(":");
    }
    function addSize(text) {
        const size = parseSize(text);
        if (!sizes.includes(size)) {
            Settings.virtualScreenSizes = [...savedSizes, size];
        }
        Settings.virtualScreenSize = size;
    }
    function removeSize(size) {
        if (Settings.virtualScreenSize === size) {
            Settings.virtualScreenSize = usualSizes[0];
        }
        Settings.virtualScreenSizes = savedSizes.filter(s => s !== size);
    }
    function toggle() {
        if (isBusy) {
            return;
        }
        failed = false;
        if (isOn) {
            turnOff();
        } else if (isInstalled) {
            isBusy = true;
            prepare.running = true;
        }
    }
    function turnOff() {
        stop();
        Umbriel.request({ cmd: "output-destroy", args: [output] });
    }
    function stop() {
        server.isStopping = server.running;
        server.running = false;
    }
    // Umbriel puts it on the right by itself.
    function place() {
        Umbriel.setConfig(`output."${output}".mode`, `${size}@60`);
        if (isOnLeft) {
            Umbriel.setConfig(`output."${output}".position`, [leftEdge - Math.ceil(size.split("x")[0] / scale), 0]);
        } else {
            // Without a warning when there was none.
            Umbriel.request({ cmd: "config-unset", args: [`output."${output}".position`] }, () => {});
        }
    }
    // Steam in Big Picture and the games open there, for Steam Link. WindowRules.qml gives the rules to Umbriel while the screen is on.
    readonly property bool hasGames: isOn && Settings.isLoaded && Umbriel.isReady && Settings.virtualScreenForGames
    readonly property var gameRules: [
        { match: { app_id: ["^steam_app_", "^gamescope$"] } },
        { match: { content_type: "game" } },
        { match: { app_id: "^steam$", title: "Big Picture" } }
    ].map(rule => Object.assign(rule, { default_output: output, default_fullscreen: true, default_focused: true }))
    onHasGamesChanged: {
        if (hasGames) {
            // Where games look for the resolution.
            Umbriel.setConfig("general.xwayland_primary_output", output);
        } else {
            Umbriel.request({ cmd: "config-unset", args: ["general.xwayland_primary_output"] }, () => {});
        }
    }
    function check() {
        finder.running = true;
    }

    // Where the real screens start.
    readonly property int leftEdge: {
        const real = Screens.all.filter(s => s.name !== output);
        return real.length > 0 ? Math.min(...real.map(s => s.position.x)) : 0;
    }
    onLeftEdgeChanged: {
        if (isOn && isOnLeft) {
            place();
        }
    }
    readonly property string wantedPlace: `${size} ${isOnLeft} ${scale}`
    onWantedPlaceChanged: {
        if (isOn) {
            place();
            // It sends a broken image after a change of size, so it starts again once that is done.
            stop();
            restart.restart();
        }
    }
    onIsOnChanged: {
        if (!isOn) {
            stop();
            viewers = 0;
        }
    }
    // It stays when the shell reloads, and only wayvnc has to start again.
    Component.onCompleted: {
        check();
        if (isOn) {
            isBusy = true;
            prepare.running = true;
        }
    }

    Timer { id: restart; interval: 700; onTriggered: server.running = root.isOn }
    Process {
        id: finder
        command: ["sh", "-c", "command -v wayvnc && command -v openssl"]
        onExited: code => root.isInstalled = code === 0
    }
    Process {
        id: prepare
        command: ["sh", Quickshell.shellPath("virtual-screen.sh"), root.folder, `${root.port}`, Keyboard.current]
        stdout: StdioCollector {
            onStreamFinished: {
                const [password, ...addresses] = text.trim().split("\n");
                root.password = password;
                root.addresses = addresses.filter(a => a);
            }
        }
        stderr: SplitParser { onRead: line => console.warn("virtual-screen:", line) }
        onExited: code => {
            root.isBusy = false;
            if (code !== 0) {
                root.failed = true;
                return;
            }
            if (root.isOn) {
                server.running = true;
                return;
            }
            root.place();
            Umbriel.request({ cmd: "output-create", args: [root.output, `${root.size}@60`] }, answer => {
                if (answer.err) {
                    console.warn("virtual-screen:", answer.err);
                    root.failed = true;
                } else {
                    server.running = true;
                }
            });
        }
    }
    Process {
        id: server
        // From here, and not because something went wrong.
        property bool isStopping: false
        command: ["wayvnc", "-C", `${root.folder}/config`, "-o", root.output, "-f", "60", "--disable-resizing", "-S", root.controlSocket]
        stderr: SplitParser { onRead: line => console.warn("wayvnc:", line) }
        // On its own when, for example, another program has the port.
        onExited: code => {
            root.viewers = 0;
            const failed = !isStopping;
            isStopping = false;
            if (failed && root.isOn) {
                root.failed = true;
                root.turnOff();
            }
        }
    }
    Process {
        running: server.running
        command: ["wayvncctl", "-S", root.controlSocket, "--wait", "--reconnect", "--json", "event-receive"]
        stdout: SplitParser {
            onRead: line => {
                const event = JSON.parse(line);
                if (event.method.startsWith("client-")) {
                    root.viewers = event.params.connection_count;
                }
            }
        }
    }
}
