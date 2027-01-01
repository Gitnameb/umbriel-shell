pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live Umbriel state and actions, through its official socket.
Singleton {
    id: root

    property var windows: []
    // The title of each window, by its id. Some change it many times a second, as a terminal with something in progress, and all that depends on the
    // windows would be worked out again: the titles of "windows" are up to date, but only this tells that they changed.
    property var titles: ({})
    property var workspaces: []
    // Name of the screen that VirtualScreen.qml creates.
    readonly property string virtualOutput: "virtual-screen"
    // Name of the screen in use.
    readonly property string focusedOutput: workspaces.find(w => w.focused)?.output ?? workspaces.find(w => w.active)?.output ?? ""
    // { names, current_index }
    property var keyboardLayouts: null
    property bool isReady: false
    // Window ids as they are placed: tiled ones from left to right and from top to bottom; then the loose ones, in the
    // order in which they were opened, so that dragging one does not move its icon.
    readonly property var order: {
        const stacking = workspaces.filter(e => e.layout === "stacking").map(e => e.id);
        const rank = w => w.floating || stacking.includes(w.workspace) ? [1, opened.indexOf(w.id)]
            : [0, w.column, ...(places[w.id] ?? [0, 0]), w.tab_index];
        const compare = (a, b) => {
            const i = a.rank.findIndex((value, n) => value !== b.rank[n]);
            return i < 0 ? 0 : a.rank[i] - b.rank[i];
        };
        return windows.map(w => ({ id: w.id, rank: rank(w) })).sort(compare).map(e => e.id);
    }
    // Umbriel lists windows by recent use, so the order in which they were opened is kept here.
    property var opened: []
    // Position of each window. One that covers the screen keeps the one it had.
    property var places: ({})
    readonly property string socketPath: Quickshell.env("UMBRIEL_SOCKET")
        || `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-${Quickshell.env("WAYLAND_DISPLAY")}.sock`

    // Whether something is in fullscreen there now, such as a game.
    function hasFullscreen(output) {
        return windows.some(w => w.fullscreen && workspaces.some(e => e.id === w.workspace && e.active && e.output === output));
    }

    // It lasts until Umbriel exits.
    function setConfig(key, value, reply) {
        request({ cmd: "config-set", args: [key, toToml(value)] }, reply);
    }
    // The same as JSON except for the tables.
    function toToml(value) {
        if (Array.isArray(value)) {
            return `[${value.map(v => toToml(v)).join(", ")}]`;
        }
        if (value !== null && typeof value === "object") {
            return `{${Object.keys(value).map(key => `${JSON.stringify(key)} = ${toToml(value[key])}`).join(", ")}}`;
        }
        return JSON.stringify(value);
    }
    // Calls reply(value) with what is in use; undefined when Umbriel does not have the option.
    function getConfig(key, reply) {
        request({ cmd: "config-get", args: [key] }, answer => reply(answer.ok?.value));
    }
    // Back to what the configuration says.
    function unsetConfig(key) {
        request({ cmd: "config-unset", args: [key] });
    }
    // A click or a finger landed on a text field.
    signal textFieldPressed()
    // Whether the focused window has a text field in use. Only known while the on-screen keyboard follows them, because
    // programs do more work when somebody is listening.
    property bool hasTextField: false
    // On its own because the original Umbriel does not have this event and closes the connection.
    Socket {
        id: fields
        property int presses: -1
        path: root.socketPath
        connected: Settings.screenKeyboardOpensOnFields
        onConnectedChanged: {
            fields.presses = -1;
            root.hasTextField = false;
            if (connected) {
                write('{"cmd":"subscribe","events":["text_input"]}\n');
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                const message = line ? JSON.parse(line) : {};
                if (message.event !== "text_input") {
                    return;
                }
                const isPress = fields.presses >= 0 && message.data.presses > fields.presses;
                fields.presses = message.data.presses;
                root.hasTextField = message.data.active;
                if (isPress) {
                    root.textFieldPressed();
                }
            }
        }
    }
    // A click on "rules" or "save_rules", next to the icon of a window.
    signal windowButtonPressed(string windowId, string button)
    // On its own for the same reason as the one above.
    Socket {
        path: root.socketPath
        connected: true
        onConnectedChanged: {
            if (connected) {
                write('{"cmd":"subscribe","events":["window_button"]}\n');
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                // The first line is empty: there is nothing to know until a click.
                const message = line ? JSON.parse(line) : {};
                if (message.event === "window_button") {
                    root.windowButtonPressed(message.data.window, message.data.button);
                }
            }
        }
    }
    // The shortcut that closes windows, while something of a shell has the keyboard: the namespace of its surface.
    signal layerCloseRequested(string name)
    // On its own for the same reason too.
    Socket {
        path: root.socketPath
        connected: true
        onConnectedChanged: {
            if (connected) {
                write('{"cmd":"subscribe","events":["layer_close"]}\n');
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                const message = line ? JSON.parse(line) : {};
                if (message.event === "layer_close") {
                    root.layerCloseRequested(message.data.namespace);
                }
            }
        }
    }
    // fields: those of the "action" request described in Umbriel's docs/user/ipc.md.
    function action(name, fields) {
        request(Object.assign({ cmd: "action", action: name }, fields ?? {}));
    }
    function request(message, reply) {
        requests.pending.push({ message, reply });
        requests.send();
    }

    Socket {
        path: root.socketPath
        connected: true
        onConnectedChanged: {
            if (connected) {
                write('{"cmd":"subscribe","events":["workspaces","windows","keyboard_layout"]}\n');
                flush();
            }
            root.isReady = connected;
        }
        parser: SplitParser {
            property string lastUntitled: ""
            onRead: line => {
                const message = JSON.parse(line);
                if (message.event === "windows") {
                    root.titles = Object.assign({}, ...message.data.map(w => ({ [w.id]: w.title })));
                    const untitled = line.replace(/"title":"(?:[^"\\]|\\.)*"/g, "");
                    if (untitled === lastUntitled) {
                        for (const w of root.windows) {
                            w.title = root.titles[w.id];
                        }
                        return;
                    }
                    lastUntitled = untitled;
                    const ids = message.data.map(v => v.id);
                    const known = root.opened.filter(id => ids.includes(id));
                    const covers = w => w.fullscreen || w.maximized || w.maximized_to_edges;
                    const places = {};
                    for (const w of message.data) {
                        places[w.id] = covers(w) && root.places[w.id] || [w.x, w.y];
                    }
                    root.places = places;
                    root.opened = known.concat(ids.filter(id => !known.includes(id)).reverse());
                    root.windows = message.data;
                } else if (message.event === "workspaces") {
                    root.workspaces = message.data;
                } else if (message.event === "keyboard_layout") {
                    root.keyboardLayouts = message.data;
                }
            }
        }
    }

    // Survives a shell reload. Stored as text because lists are not kept.
    onOpenedChanged: saved.opened = JSON.stringify(opened)
    PersistentProperties {
        id: saved
        reloadableId: "umbriel"
        property string opened: "[]"
        onReloaded: {
            const before = JSON.parse(opened);
            root.opened = before.concat(root.opened.filter(id => !before.includes(id)));
        }
    }

    // Umbriel serves one request per connection, so they are sent one by one.
    Socket {
        id: requests
        property var pending: []
        property var current: null
        path: root.socketPath
        function send() {
            if (!connected && pending.length > 0) {
                connected = true;
            }
        }
        onConnectedChanged: {
            if (connected) {
                current = pending.shift();
                write(JSON.stringify(current.message) + "\n");
                flush();
            } else {
                Qt.callLater(send);
            }
        }
        parser: SplitParser {
            onRead: line => {
                const answer = JSON.parse(line);
                if (requests.current.reply) {
                    requests.current.reply(answer);
                } else if (answer.err) {
                    console.warn("Umbriel:", answer.err);
                }
                requests.connected = false;
            }
        }
    }
}
