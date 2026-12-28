pragma Singleton
import QtQuick
import Quickshell

// Window rules that the shell adds to the ones of the configuration of Umbriel: how the title bar looks, the opacity, what is chosen for
// each application, and the games of the virtual screen. A list replaces the one that was there, so everything goes together
// and in order: when two rules say something different, the last one wins.
Singleton {
    id: root
    // { app id: { workspace, opens, width, height, position, pinned, fixedResolution, titleBar, opacity, hidden } }, with only
    // what was chosen. "opens" is "tiled", "floating", "maximized" or "fullscreen", and "position", an anchor of Umbriel.
    readonly property var apps: JSON.parse(JSON.stringify(Settings.appRules))
    // False with an Umbriel that does not have that rule.
    property bool canFixResolution: true

    function set(appId, values) {
        const app = Object.assign({}, apps[appId], values);
        // Without the ones that go back to undefined.
        const others = Object.assign({}, apps, { [appId]: JSON.parse(JSON.stringify(app)) });
        if (Object.keys(others[appId]).length === 0) {
            delete others[appId];
        }
        Settings.appRules = others;
    }
    function remove(appId) {
        const others = Object.assign({}, apps);
        delete others[appId];
        Settings.appRules = others;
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
    function appRule(appId, app) {
        const rule = { match: { app_id: `^${appId.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}$` } };
        if (app.workspace) {
            rule.default_workspace = app.workspace;
        }
        if (app.opens === "tiled" || app.opens === "floating") {
            rule.default_floating = app.opens === "floating";
        } else if (app.opens === "maximized") {
            rule.default_maximize = true;
        } else if (app.opens === "fullscreen") {
            rule.default_fullscreen = true;
        }
        if (app.pinned) {
            rule.default_pinned = true;
        }
        if (app.width) {
            rule.default_floating_size_px = { width: app.width, height: app.height };
        }
        if (app.position) {
            const margin = app.position === "center" ? 0 : 20;
            rule.default_position = { anchor: app.position, x: margin, y: margin };
        }
        if (app.fixedResolution && canFixResolution) {
            rule.default_fixed_resolution = true;
        }
        if (app.titleBar !== undefined) {
            // Whoever asks for it gets it, even if the application draws its own.
            rule.title_bar = app.titleBar ? "forced" : titleBarMode === "off" ? "off" : "mod_held";
            Object.assign(rule, sizes(app.titleBar));
        }
        if (app.opacity !== undefined) {
            rule.opacity = app.opacity;
        }
        if (app.hidden) {
            rule.block_capture = true;
        }
        return rule;
    }
    readonly property var appRules: Object.keys(apps).map(appId => appRule(appId, apps[appId]))

    property string sent: "[]"
    readonly property string wanted: Umbriel.isReady && Settings.isLoaded
        ? JSON.stringify([[...barRules, ...opacityRules], appRules, VirtualScreen.hasGames ? VirtualScreen.gameRules : []]) : ""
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
        const [general, apps, games] = JSON.parse(wanted);
        const text = JSON.stringify([general, apps, games]);
        if (text === sent) {
            return;
        }
        sent = text;
        if (general.length + apps.length + games.length === 0) {
            drop();
            return;
        }
        Umbriel.setConfig("window_rule", [...general, ...configured, ...apps, ...games], answer => {
            if (answer.err && canFixResolution && text.includes("default_fixed_resolution")) {
                canFixResolution = false;
            } else if (answer.err) {
                console.warn("Umbriel:", answer.err);
            }
        });
    }
}
