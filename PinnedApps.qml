pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Applications whose icon stays in the bar when they are closed: in which workspace and in which place, where their loose windows were, and whether
// they open when the session starts.
Singleton {
    id: root
    // [{ id, app, workspace, output, opensAtStart, remembers, floats, width, height, x, y, place }], in order. "id" is that of the menu entry and
    // "app" the one that its windows say. Copied because the lists that come from the file are not arrays.
    readonly property var all: JSON.parse(JSON.stringify(Settings.pinnedApps))
    // Without the ones that were uninstalled, which come back if they are installed again.
    readonly property var installed: all.filter(p => entry(p.id))

    function entry(id) {
        return DesktopEntries.applications.values.find(a => a.id === id) ?? null;
    }
    function find(id) {
        return installed.find(p => p.id === id) ?? null;
    }
    // Those of a workspace, as Umbriel describes it.
    function of(workspace) {
        const outputs = Umbriel.workspaces.map(w => w.output);
        // Without its screen, in the first one.
        return installed.filter(p => p.workspace === workspace.index && (outputs.includes(p.output) ? p.output : outputs[0]) === workspace.output);
    }
    function idOf(window) {
        return window && !window.parent ? Apps.ofWindow(window.app_id)?.id ?? "" : "";
    }
    function windowOf(pin) {
        const theirs = Umbriel.windows.filter(w => idOf(w) === pin.id);
        return theirs.find(w => w.active) ?? theirs[0] ?? null;
    }
    function change(id, values) {
        Settings.pinnedApps = all.map(p => p.id === id ? Object.assign({}, p, values) : p);
    }
    function pin(window) {
        const workspace = Umbriel.workspaces.find(w => w.id === window.workspace);
        const id = idOf(window);
        if (id !== "" && !find(id)) {
            const before = workspace ? icons(workspace) : [];
            Settings.pinnedApps = [...all, { id, app: window.app_id, workspace: workspace?.index ?? 1, output: window.output, opensAtStart: false, remembers: true }];
            // Its icon does not move.
            if (workspace) {
                Settings.pinnedApps = arranged(all, workspace, before);
            }
            remember();
        }
    }
    function unpin(id) {
        Settings.pinnedApps = all.filter(p => p.id !== id);
    }
    // The icons of a workspace: the ids of its windows, and "pin:" with the id of each pinned application without them. The tiled ones
    // follow the screen. The closed and the floating ones stay where they were among the others.
    function icons(workspace) {
        const windows = Umbriel.order.map(id => Umbriel.windows.find(w => w.id === id)).filter(w => w && w.workspace === workspace.id && !w.scratchpad);
        const pins = of(workspace).map(p => ({ id: p.id, place: p.place ?? 100, theirs: windows.filter(w => idOf(w) === p.id) }))
            .map(p => Object.assign(p, { isFree: p.theirs.every(w => isLoose(w)) }));
        const free = pins.filter(p => p.isFree);
        const list = windows.filter(w => !free.some(p => p.theirs.includes(w))).map(w => w.id);
        const first = p => list.indexOf(p.theirs[0]?.id ?? `pin:${p.id}`);
        pins.forEach((p, i) => {
            if (p.isFree) {
                const after = Math.max(-1, ...pins.slice(0, i).map(first)) + 1;
                const before = Math.min(list.length, ...pins.slice(i + 1).map(first).filter(n => n >= 0));
                list.splice(Math.max(after, Math.min(before, p.place)), 0, ...(p.theirs.length > 0 ? p.theirs.map(w => w.id) : [`pin:${p.id}`]));
            }
        });
        return list;
    }
    // In stacking no window is tiled, and Umbriel does not call them floating.
    function isLoose(window) {
        return window.floating || Umbriel.workspaces.find(e => e.id === window.workspace)?.layout === "stacking";
    }
    // The pins with the order and the places of those icons.
    function arranged(pins, workspace, icons) {
        const place = p => icons.findIndex(icon => icon === `pin:${p.id}` || idOf(Umbriel.windows.find(w => w.id === icon)) === p.id);
        const theirs = of(workspace).map(p => p.id);
        const isHere = p => theirs.includes(p.id) && place(p) >= 0;
        const sorted = pins.filter(isHere).map(p => Object.assign({}, p, { place: place(p) })).sort((a, b) => a.place - b.place);
        return pins.map(p => isHere(p) ? sorted.shift() : p);
    }
    // Among the icons of its workspace. Only for those that do not follow the screen.
    function move(id, workspace, steps) {
        const before = icons(workspace);
        const isIts = icon => icon === `pin:${id}` || idOf(Umbriel.windows.find(w => w.id === icon)) === id;
        const rest = before.filter(icon => !isIts(icon));
        rest.splice(Math.max(0, Math.min(rest.length, before.findIndex(isIts) + steps)), 0, ...before.filter(isIts));
        Settings.pinnedApps = arranged(all, workspace, rest);
    }
    // The window it has, wherever it is, or a new one.
    function open(pin) {
        const window = windowOf(pin);
        if (window) {
            Umbriel.action("window-focus", { window: window.id });
        } else {
            Apps.open(entry(pin.id));
        }
    }

    // Loose windows open where they were and with their size. The tiled ones go where the layout says.
    readonly property var windowRules: installed.filter(p => p.remembers && p.floats)
        .map(p => ({ app: p.app, opens: "floating", width: p.width, height: p.height, position: "saved", x: p.x, y: p.y }))
    readonly property bool canRemember: Settings.isLoaded && !isStarting && installed.length > 0
    onCanRememberChanged: rememberDelay.start()
    Connections {
        target: Umbriel
        enabled: root.canRemember
        function onWindowsChanged() { rememberDelay.start(); }
    }
    Timer { id: rememberDelay; interval: 1000; onTriggered: root.remember() }
    // How the master layout is configured.
    property var master: ({})
    function remember() {
        if (!canRemember) {
            return;
        }
        Umbriel.getConfig("layout.master", value => master = value ?? {});
        Umbriel.request({ cmd: "outputs" }, answer => {
            const placed = Umbriel.workspaces.reduce((pins, workspace) => arranged(pins, workspace, icons(workspace)), all);
            const changed = placed.map(p => {
                const w = p.remembers ? windowOf(p) : null;
                const output = (answer.ok ?? []).find(o => o.name === w?.output);
                if (!output || w.minimized || w.scratchpad || w.fullscreen || w.maximized || w.maximized_to_edges) {
                    return p;
                }
                const layout = Umbriel.workspaces.find(e => e.id === w.workspace)?.layout;
                const floats = isLoose(w);
                // It may float only because there was no room left among the tiled ones, which is not for the next time.
                const tiled = Umbriel.windows.filter(o => o.workspace === w.workspace && !o.floating).length;
                if (floats && !p.floats && layout === "master" && master.max_tiled > 0 && tiled >= master.max_tiled) {
                    return p;
                }
                return Object.assign({}, p, floats ? {
                    floats, width: w.w, height: w.h, x: w.x - output.position.x - output.usable_area.x, y: w.y - output.position.y - output.usable_area.y
                } : { floats });
            });
            if (JSON.stringify(changed) !== JSON.stringify(all)) {
                Settings.pinnedApps = changed;
            }
        });
    }

    readonly property bool isReady: Settings.isLoaded && Umbriel.isReady && DesktopEntries.applications.values.length > 0
    onIsReadyChanged: start()
    Component.onCompleted: start()
    function start() {
        if (isReady) {
            firstTime.running = true;
        }
    }
    // Once in each session, even if the shell starts again: the socket of Umbriel is another one in each. It tells the ones that the
    // system opens by itself.
    Process {
        id: firstTime
        command: ["sh", "-c", `
            mark="$XDG_RUNTIME_DIR/$(basename "$UMBRIEL_SOCKET").started"
            session=$(stat -c %i-%Y "$UMBRIEL_SOCKET") || exit
            [ "$(cat "$mark" 2>/dev/null)" != "$session" ] || exit
            echo "$session" > "$mark"
            echo first
            systemctl --user --quiet is-active xdg-desktop-autostart.target || exit 0
            ls "\${XDG_CONFIG_HOME:-$HOME/.config}/autostart" /etc/xdg/autostart 2>/dev/null`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [first, ...files] = text.split("\n");
                if (first === "first") {
                    Umbriel.getConfig("layout.master", value => {
                        root.master = value ?? {};
                        root.waiting = root.installed.filter(p => p.opensAtStart && !files.includes(`${p.id}.desktop`));
                        root.isStarting = root.waiting.length > 0;
                    });
                }
            }
        }
    }
    property var waiting: []
    property bool isStarting: false
    // Each one goes to its workspace, without taking the view there.
    readonly property var startRules: !isStarting ? [] : installed.filter(p => p.opensAtStart).map(p => ({ app: p.app, workspace: p.workspace, output: p.output }))
    // So that they end up on screen as in the bar: the master layout puts each new window before the others, except for the first.
    function inOpeningOrder(pins) {
        const places = pins.map(p => `${p.output} ${p.workspace}`).filter((place, i, places) => places.indexOf(place) === i);
        return [].concat(...places.map(place => {
            const here = pins.filter(p => `${p.output} ${p.workspace}` === place);
            const floating = here.filter(p => p.remembers && p.floats);
            const [first, ...rest] = here.filter(p => !floating.includes(p));
            if (!first) {
                return floating;
            }
            const layout = Umbriel.workspaces.find(w => `${w.output} ${w.index}` === place)?.layout;
            if (layout !== "master" || master.new_on_top === false) {
                return [first, ...rest, ...floating];
            }
            // The ones that do not fit float, and go last.
            const fit = master.max_tiled > 0 ? master.max_tiled - 1 : rest.length;
            return [first, ...rest.slice(0, fit).reverse(), ...rest.slice(fit), ...floating];
        }));
    }
    // One at a time, each when the one before has its window or is taking too long.
    Timer {
        property var current: null
        property int checks: 0
        interval: 300
        repeat: true
        running: root.isStarting
        onRunningChanged: checks = 0
        onTriggered: {
            checks += 1;
            // The bar, and the rules, go first.
            if (current === null ? checks < 4 : !root.windowOf(current) && checks < 30) {
                return;
            }
            checks = 0;
            if (root.waiting.length === 0) {
                root.isStarting = false;
                current = null;
                return;
            }
            if (current === null) {
                // Not before: the workspaces may have just got their layout.
                root.waiting = root.inOpeningOrder(root.waiting);
            }
            current = root.waiting[0];
            root.waiting = root.waiting.slice(1);
            if (!root.windowOf(current)) {
                Apps.open(root.entry(current.id));
            }
        }
    }
}
