pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Windows whose icon stays in the bar when they are closed. Each pin is a slot for one window of an application, so two pinned terminals
// are two slots, each with its place among the others and where its window floated. All of them can open when the session starts.
Singleton {
    id: root
    // [{ key, id, app, workspace, output, remembers, floats, overflows, width, height, x, y, place }], in order. "id" is that of
    // the menu entry and "app" the one that its windows say. "floats" is by choice, and "overflows", for not fitting among the tiled ones.
    // Copied because the lists that come from the file are not arrays.
    readonly property var all: JSON.parse(JSON.stringify(Settings.pinnedApps)).map(p => Object.assign({ key: p.id }, p))
    // Without the ones that were uninstalled, which come back if they are installed again.
    readonly property var installed: all.filter(p => entry(p.id))

    function entry(id) {
        return DesktopEntries.applications.values.find(a => a.id === id) ?? null;
    }
    function find(key) {
        return installed.find(p => p.key === key) ?? null;
    }
    // With a number when there are more of the same application.
    function name(pin) {
        const same = installed.filter(p => p.id === pin?.id);
        const number = same.findIndex(p => p.key === pin?.key) + 1;
        return (entry(pin?.id)?.name ?? "") + (same.length > 1 ? ` ${number}` : "");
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

    // The slot of each window, by its id; empty for the ones that opened without a free one.
    property var owners: ({})
    onOwnersChanged: saved.owners = JSON.stringify(owners)
    PersistentProperties {
        id: saved
        reloadableId: "pinnedWindows"
        property string owners: "{}"
        onReloaded: root.owners = JSON.parse(owners)
    }
    function windowOf(pin) {
        return Umbriel.windows.find(w => owners[w.id] === pin.key) ?? null;
    }
    function ofWindow(window) {
        return find(owners[window?.id] ?? "");
    }
    // The slots in use. With no window left "owners" still has the last one.
    function takenSlots() {
        return Umbriel.windows.map(w => owners[w.id]).filter(key => key);
    }
    // While starting, the windows may be known before the pins: the ones left without a slot get another chance.
    property bool isSettled: false
    // A new window takes the slot that was opening, or the first free one that its application has in that workspace.
    function claim() {
        if (!isReady || Umbriel.windows.length === 0) {
            return;
        }
        const next = {};
        for (const id of Umbriel.order) {
            const window = Umbriel.windows.find(w => w.id === id);
            const app = idOf(window);
            const workspace = Umbriel.workspaces.find(w => w.id === window.workspace);
            if (owners[id] || id in owners && isSettled) {
                next[id] = owners[id];
            // At first the windows are known before the workspaces.
            } else if (app !== "" && workspace) {
                const isFree = p => p.id === app && !takenSlots().includes(p.key) && !Object.values(next).includes(p.key);
                next[id] = (opening.map(key => find(key)).find(p => p && isFree(p)) ?? of(workspace).find(isFree))?.key ?? "";
            }
        }
        if (JSON.stringify(next) !== JSON.stringify(owners)) {
            owners = next;
            opening = opening.filter(key => !Object.values(next).includes(key));
        }
    }
    Connections {
        target: Umbriel
        function onWindowsChanged() {
            root.claim();
            rememberDelay.start();
        }
        function onWorkspacesChanged() { root.claim(); }
    }

    function change(key, values) {
        Settings.pinnedApps = all.map(p => p.key === key ? Object.assign({}, p, values) : p);
    }
    // An AppImage that is not in the menu gets an entry there, which goes with its last pin. As in appimage.py.
    readonly property string prefix: "umbriel-edit-pinned-"
    function isOnlyPinned(id) {
        return (id ?? "").startsWith(prefix);
    }
    function canPin(window) {
        return idOf(window) !== "" || !window?.parent && Boolean(Icons.carried[window?.app_id]?.file);
    }
    // The window that waits for its entry.
    property string entering: ""
    Process {
        id: entries
        onExited: code => {
            if (code !== 0) {
                root.entering = "";
            }
        }
    }
    readonly property var entered: Umbriel.windows.find(w => w.id === entering && idOf(w) !== "") ?? null
    onEnteredChanged: {
        if (entered) {
            const window = entered;
            entering = "";
            pin(window);
        }
    }
    function forget(id) {
        if (isOnlyPinned(id) && !all.some(p => p.id === id)) {
            Quickshell.execDetached([Quickshell.shellPath("appimage.py"), "unpin", id]);
        }
    }
    // From the menu, where it is there once.
    function unpinApp(id) {
        all.filter(p => p.id === id).forEach(p => unpin(p.key));
        forget(id);
    }
    function pin(window) {
        if (idOf(window) === "" && canPin(window) && !entries.running) {
            entering = window.id;
            entries.exec([Quickshell.shellPath("appimage.py"), "pin", window.pid, window.app_id]);
            return;
        }
        const workspace = Umbriel.workspaces.find(w => w.id === window.workspace);
        const id = idOf(window);
        if (id === "" || ofWindow(window)) {
            return;
        }
        let key = id;
        for (let n = 2; all.some(p => p.key === key); n++) {
            key = `${id} ${n}`;
        }
        const before = workspace ? icons(workspace) : [];
        Settings.pinnedApps = [...all, { key, id, app: window.app_id, workspace: workspace?.index ?? 1, output: window.output, remembers: true }];
        owners = Object.assign({}, owners, { [window.id]: key });
        // Its icon does not move.
        if (workspace) {
            Settings.pinnedApps = arranged(all, workspace, before);
        }
        remember();
    }
    function unpin(key) {
        const window = windowOf({ key });
        if (window) {
            owners = Object.assign({}, owners, { [window.id]: "" });
        }
        const id = all.find(p => p.key === key)?.id;
        Settings.pinnedApps = all.filter(p => p.key !== key);
        forget(id);
    }

    // The icons of a workspace: the ids of its windows, and "pin:" with the key of each slot without one there. They follow the screen,
    // with the loose windows at the end. The closed ones, and those that float by choice, stay where they were among the others.
    function icons(workspace) {
        const windows = Umbriel.order.map(id => Umbriel.windows.find(w => w.id === id)).filter(w => w && w.workspace === workspace.id && !w.scratchpad);
        const pins = of(workspace).map(p => {
            const window = windows.find(w => owners[w.id] === p.key) ?? null;
            return { icon: window?.id ?? `pin:${p.key}`, place: p.place ?? 100, isFree: !window || isMovable(p, window) };
        });
        const list = windows.map(w => w.id).filter(id => !pins.some(p => p.isFree && p.icon === id));
        pins.forEach((p, i) => {
            if (p.isFree) {
                const after = Math.max(-1, ...pins.slice(0, i).map(o => list.indexOf(o.icon))) + 1;
                const before = Math.min(list.length, ...pins.slice(i + 1).map(o => list.indexOf(o.icon)).filter(n => n >= 0));
                list.splice(Math.max(after, Math.min(before, p.place)), 0, p.icon);
            }
        });
        return list;
    }
    function layoutOf(window) {
        return Umbriel.workspaces.find(e => e.id === window.workspace)?.layout ?? "";
    }
    function isMovable(pin, window) {
        return window.floating && (pin.floats ?? false) || layoutOf(window) === "stacking";
    }
    // The pins with the order and the places of those icons.
    function arranged(pins, workspace, icons) {
        const place = p => icons.findIndex(icon => icon === `pin:${p.key}` || owners[icon] === p.key);
        const here = of(workspace).map(p => p.key);
        const isHere = p => here.includes(p.key) && place(p) >= 0;
        const sorted = pins.filter(isHere).map(p => Object.assign({}, p, { place: place(p) })).sort((a, b) => a.place - b.place);
        return pins.map(p => isHere(p) ? sorted.shift() : p);
    }
    // Among the icons of its workspace. Only for those that do not follow the screen.
    function move(key, workspace, steps) {
        const list = icons(workspace);
        const from = list.findIndex(icon => icon === `pin:${key}` || owners[icon] === key);
        const [icon] = list.splice(from, 1);
        list.splice(Math.max(0, Math.min(list.length, from + steps)), 0, icon);
        Settings.pinnedApps = arranged(all, workspace, list);
    }

    // The keys of the ones that were asked to open and have no window yet.
    property var opening: []
    // Its window, wherever it is, or a new one.
    function open(pin) {
        const window = windowOf(pin);
        if (window) {
            Umbriel.action("window-focus", { window: window.id });
        } else if (!opening.includes(pin.key)) {
            opening = [...opening, pin.key];
            launch.pins = [...launch.pins, pin];
            launch.start();
            givingUp.restart();
        }
    }
    // After the rules for it.
    Timer {
        id: launch
        property var pins: []
        interval: 150
        onTriggered: {
            const ready = pins;
            pins = [];
            ready.forEach(p => Apps.open(root.entry(p.id)));
        }
    }
    Timer { id: givingUp; interval: 10000; onTriggered: root.opening = [] }

    // Where the next window of each application goes if it floats: the rules cannot tell one window from another before it opens.
    readonly property var windowRules: {
        const workspace = Umbriel.workspaces.find(w => w.focused) ?? Umbriel.workspaces.find(w => w.active);
        const here = workspace ? of(workspace) : [];
        const taken = takenSlots();
        const next = {};
        for (const pin of [...opening.map(key => find(key)).filter(p => p), ...here]) {
            if (!taken.includes(pin.key) && !(pin.id in next)) {
                next[pin.id] = pin;
            }
        }
        return Object.values(next).filter(p => p.remembers && p.width)
            .map(p => ({ app: p.app, opens: p.floats ? "floating" : undefined, width: p.width, height: p.height, position: "saved", x: p.x, y: p.y }));
    }
    readonly property bool canRemember: isReady && !isStarting && installed.length > 0
    onCanRememberChanged: rememberDelay.start()
    Timer { id: rememberDelay; interval: 1000; onTriggered: root.settle() }
    function settle() {
        claim();
        isSettled = isReady;
        remember();
    }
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
                const workspace = Umbriel.workspaces.find(e => e.id === w?.workspace);
                // What happens to it in another workspace is not for the next time that it opens in its own.
                const isHome = workspace !== undefined && of(workspace).some(o => o.key === p.key);
                if (!output || !isHome || w.minimized || w.scratchpad || w.fullscreen || w.maximized || w.maximized_to_edges) {
                    return p;
                }
                const layout = layoutOf(w);
                // In stacking no window is tiled, and Umbriel does not call them floating.
                if (!w.floating && layout !== "stacking") {
                    return Object.assign({}, p, { floats: false, overflows: undefined });
                }
                const tiled = Umbriel.windows.filter(o => o.workspace === w.workspace && !o.floating).length;
                // Once it did not fit, it goes on like that until it is tiled, even if there is room later.
                const overflows = w.floating && !p.floats && (p.overflows || layout === "master" && master.max_tiled > 0 && tiled >= master.max_tiled);
                return Object.assign({}, p, {
                    floats: w.floating && !overflows, overflows: overflows || undefined,
                    width: w.w, height: w.h, x: w.x - output.position.x - output.usable_area.x, y: w.y - output.position.y - output.usable_area.y
                });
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
            claim();
            rememberDelay.start();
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
                        root.waiting = root.installed.filter(p => Settings.opensPinnedApps && !files.includes(`${p.id}.desktop`));
                        root.isStarting = root.waiting.length > 0;
                    });
                }
            }
        }
    }
    property var waiting: []
    property bool isStarting: false
    // The one that opens goes to its workspace, without taking the view there.
    readonly property var startRules: isStarting ? opening.map(key => find(key)).filter(p => p) : []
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
                root.opening = [];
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
                root.opening = [];
                root.open(current);
            }
        }
    }
}
