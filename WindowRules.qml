pragma Singleton
import QtQuick
import Quickshell

// Window rules that the shell adds to the ones of the configuration of Umbriel: how the title bar looks, the opacity, what is
// chosen for each window, and the games of the virtual screen. A list replaces the one that was there, so everything goes
// together and in order: when two rules say something different, the last one wins.
Singleton {
    id: root
    // [{ app, title, workspace, opens, width, height, position, x, y, pinned, fixedResolution, virtualScreen, titleBar, opacity, hidden }], with
    // only what was chosen. "app" is the id that the windows say, and "title", if there is one, leaves out those with another.
    // "opens" is "tiled", "floating", "maximized" or "fullscreen", and "position", an anchor of Umbriel, or "saved" for x and y.
    readonly property var windows: JSON.parse(JSON.stringify(Settings.windowRules))
    // False with an Umbriel that does not have that rule.
    property bool canFixResolution: true

    // Null without rules. An empty title is for all the windows of the application.
    function of(app, title) {
        return windows.find(r => r.app === app && (r.title ?? "") === title) ?? null;
    }
    function set(app, title, values) {
        const old = of(app, title);
        // Without the ones that go back to undefined.
        const rule = JSON.parse(JSON.stringify(Object.assign({}, old ?? { app, title: title || undefined }, values)));
        if (Object.keys(rule).every(key => key === "app" || key === "title")) {
            remove(app, title);
        } else {
            Settings.windowRules = old ? windows.map(r => r === old ? rule : r) : [...windows, rule];
        }
    }
    function remove(app, title) {
        const old = of(app, title);
        Settings.windowRules = windows.filter(r => r !== old);
    }

    // The title of the rules that a window follows; empty when they are those of all the windows of its application.
    function titleFor(window) {
        // Without an id only the title tells it from the others, and the rules of all of them are not for one that belongs to another.
        return window.app_id === "" || window.parent || of(window.app_id, window.title) ? window.title : "";
    }
    // From now on it opens as it is now: where, how and with which size. The rest of its rules stay.
    function save(window) {
        Umbriel.request({ cmd: "outputs" }, answer => {
            const output = (answer.ok ?? []).find(o => o.name === window.output);
            const workspace = Umbriel.workspaces.find(e => e.id === window.workspace);
            const opens = window.fullscreen ? "fullscreen" : window.maximized || window.maximized_to_edges ? "maximized"
                // In stacking no window is tiled, and Umbriel does not call them floating.
                : window.floating || workspace?.layout === "stacking" ? "floating" : "tiled";
            const floats = opens === "floating";
            const values = {
                // Tiled is how they open anyway, and saying it would also tile the ones that float by themselves.
                opens: opens === "tiled" ? undefined : opens,
                // A pinned one is in all of them.
                workspace: window.pinned ? undefined : workspace?.index,
                width: floats ? window.w : undefined,
                height: floats ? window.h : undefined,
                position: floats && output ? "saved" : undefined,
                x: floats && output ? window.x - output.position.x - output.usable_area.x : undefined,
                y: floats && output ? window.y - output.position.y - output.usable_area.y : undefined,
                pinned: window.pinned || undefined,
                fixedResolution: window.fixed_resolution ? true : undefined
            };
            set(window.app_id, titleFor(window), values);
            const how = [Translations.t[opens]];
            if (values.workspace) {
                how.unshift(Translations.t.workspace.arg(values.workspace));
            }
            if (floats) {
                how.push(`${values.width} × ${values.height}`);
            }
            if (values.pinned) {
                how.push(Translations.t.pinned);
            }
            const app = Apps.ofWindow(window.app_id);
            const name = app?.name ?? (window.app_id || window.title);
            Quickshell.execDetached(["notify-send", "--transient", "-a", name, "-i", app?.icon ?? "", Translations.t.windowSaved, how.join(" · ")]);
        });
    }
    // The buttons that Umbriel puts next to the icon of the application.
    Connections {
        target: Umbriel
        function onWindowButtonPressed(windowId, button) {
            const window = Umbriel.windows.find(w => w.id === windowId);
            if (window && button === "rules") {
                Menus.openRules(window);
            } else if (window && button === "save_rules") {
                root.save(window);
            }
        }
    }

    // From the configuration; null until they are read.
    property var configured: null
    property var titleBar: ({})
    readonly property string titleBarMode: UmbrielSettings.chosen["appearance.title_bar.mode"] ?? titleBar.mode ?? ""
    // The buttons that appear while holding Super can be larger than what fits well in a bar.
    readonly property var barSizes: ({ height: 32, button_size: 22, button_gap: 6, button_padding: 8, button_corner_radius: 6, button_glyph_size: 10 })
    function sizes(inBar) {
        const rule = {};
        for (const key in barSizes) {
            if (key in titleBar) {
                rule[`title_bar_${key}`] = inBar ? Math.min(titleBar[key], barSizes[key]) : titleBar[key];
            }
        }
        return rule;
    }

    readonly property var barRules: {
        if (["on", "forced", "negotiated"].includes(titleBarMode)) {
            return [sizes(true)];
        }
        // In stacking no window is tiled, and Umbriel does not call them floating.
        return titleBarMode === "mod_held" && Settings.titleBarOnFloating
            ? [{ is_floating: true }, { layout: "stacking" }].map(match => Object.assign({ match, title_bar: "on" }, sizes(true))) : [];
    }
    readonly property var opacityRules: {
        const rules = [];
        if (Settings.windowOpacity < 1) {
            rules.push({ opacity: Settings.windowOpacity });
        }
        if (Settings.unfocusedOpacity < Settings.windowOpacity) {
            // Not the pinned ones, such as a floating video, which are there to be looked at from other windows.
            rules.push({ match: { is_focused: false, is_pinned: false }, opacity: Settings.unfocusedOpacity });
        }
        return rules;
    }
    function exactly(text) {
        return `^${text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}$`;
    }
    function match(window) {
        const match = {};
        if (window.app) {
            match.app_id = exactly(window.app);
        }
        if (window.title) {
            match.title = exactly(window.title);
        }
        return match;
    }
    // How it opens. Those of all the windows of an application leave out the ones that belong to another, such as the one to
    // choose a file, which float over it.
    function openingRule(window) {
        const rule = { match: match(window) };
        if (!window.title) {
            rule.match.is_dialog = false;
        }
        // Only while it is on. Its workspaces are others, and the chosen one might not be the one on display.
        if (window.virtualScreen && VirtualScreen.isOn) {
            rule.default_output = VirtualScreen.output;
        } else if (window.workspace) {
            rule.default_workspace = window.workspace;
        }
        if (window.opens === "tiled" || window.opens === "floating") {
            rule.default_floating = window.opens === "floating";
        } else if (window.opens === "maximized") {
            rule.default_maximize = true;
        } else if (window.opens === "fullscreen") {
            rule.default_fullscreen = true;
        }
        if (window.pinned) {
            rule.default_pinned = true;
        }
        if (window.width) {
            rule.default_floating_size_px = { width: window.width, height: window.height };
        }
        if (window.position === "saved") {
            rule.default_position = { anchor: "top_left", x: window.x, y: window.y };
        } else if (window.position) {
            const margin = window.position === "center" ? 0 : 20;
            rule.default_position = { anchor: window.position, x: margin, y: margin };
        }
        if (window.fixedResolution && canFixResolution) {
            rule.default_fixed_resolution = true;
        }
        return rule;
    }
    // How it looks, for the windows that belong to it too.
    function lookRule(window) {
        const rule = { match: match(window) };
        if (window.titleBar !== undefined) {
            // Whoever asks for it gets it, even if the application draws its own.
            rule.title_bar = window.titleBar ? "forced" : titleBarMode === "off" ? "off" : "mod_held";
            Object.assign(rule, sizes(window.titleBar));
        }
        if (window.opacity !== undefined) {
            rule.opacity = window.opacity;
        }
        if (window.hidden) {
            rule.block_capture = true;
        }
        return rule;
    }
    // The ones with a title go last, to win.
    readonly property var windowRules: [...PinnedApps.windowRules, ...windows.filter(r => !r.title), ...windows.filter(r => r.title)]
        .reduce((rules, r) => rules.concat([openingRule(r), lookRule(r)].filter(rule => Object.keys(rule).length > 1)), [])

    // Of the ones that open with the session. They go before what is chosen for each window.
    readonly property var startRules: PinnedApps.startRules.map(p => Object.assign({
        match: Object.assign(match(p), { is_dialog: false }), default_workspace: p.workspace, default_focused: false
    }, Umbriel.workspaces.some(w => w.output === p.output) ? { default_output: p.output } : {}))

    property string sent: "[]"
    readonly property string wanted: Umbriel.isReady && Settings.isLoaded
        ? JSON.stringify([[...barRules, ...opacityRules, ...startRules], windowRules, VirtualScreen.hasGames ? VirtualScreen.gameRules : []]) : ""
    // Not restarted, so that it also changes while a slider moves.
    onWantedChanged: delay.start()
    Component.onCompleted: delay.start()
    Timer { id: delay; interval: 50; onTriggered: root.send() }

    function drop() {
        // Without a warning when there were none.
        Umbriel.request({ cmd: "config-unset", args: ["window_rule"] }, () => {});
    }
    function send() {
        if (wanted === "") {
            return;
        }
        if (configured === null) {
            // The ones of an earlier run of the shell may still be there.
            drop();
            Umbriel.getConfig("appearance.title_bar", value => titleBar = value ?? {});
            Umbriel.getConfig("window_rule", value => {
                configured = value ?? [];
                delay.start();
            });
            return;
        }
        const [general, chosen, games] = JSON.parse(wanted);
        const text = JSON.stringify([general, chosen, games]);
        if (text === sent) {
            return;
        }
        sent = text;
        if (general.length + chosen.length + games.length === 0) {
            drop();
            return;
        }
        Umbriel.setConfig("window_rule", [...general, ...configured, ...chosen, ...games], answer => {
            if (answer.err && canFixResolution && text.includes("default_fixed_resolution")) {
                canFixResolution = false;
            } else if (answer.err) {
                console.warn("Umbriel:", answer.err);
            }
        });
    }
}
