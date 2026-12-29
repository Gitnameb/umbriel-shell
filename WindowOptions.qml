import QtQuick

// Options of a window: what its application offers and what Umbriel can do with it.
Column {
    id: root
    required property var windowInfo
    required property var app
    readonly property var workspace: Umbriel.workspaces.find(e => e.id === windowInfo.workspace) ?? null
    readonly property int contentWidth: 250
    signal chosen

    spacing: 2

    // These Umbriel actions only apply to the focused window.
    function withFocus(action, fields) {
        if (!windowInfo.active) {
            Umbriel.action("window-focus", { window: windowInfo.id });
        }
        Umbriel.action(action, fields);
    }
    function withId(action) {
        Umbriel.action(action, { window: windowInfo.id });
    }

    component Option: ShellButton {
        width: root.contentWidth
        maxWidth: root.contentWidth
        onClicked: root.chosen()
    }
    component Line: Item {
        width: root.contentWidth
        height: 7
        Rectangle { y: 3; width: parent.width; height: 1; color: Theme.highlight }
    }

    // Applications declare these options in their .desktop file.
    Repeater {
        model: root.app?.actions ?? []
        Option {
            required property var modelData
            glyph: Apps.actionGlyph(modelData.id)
            text: modelData.name
            onClicked: Apps.open(root.app, modelData)
        }
    }
    Option {
        visible: root.app !== null && !root.app.actions.some(a => a.id === "new-window")
        glyph: "new-window"
        text: Translations.t.openAgain
        onClicked: Apps.open(root.app)
    }
    Option {
        id: muteOption
        readonly property var sound: AppSounds.ofWindow(root.windowInfo)
        readonly property bool isMuted: AppSounds.isMuted(sound)
        visible: sound !== null
        glyph: isMuted ? "volume-2" : "volume-off"
        text: isMuted ? Translations.t.unmute : Translations.t.mute
        onClicked: AppSounds.toggleMuted(sound)
    }
    Line { visible: root.app !== null || muteOption.sound !== null }

    Option {
        visible: (root.windowInfo.minimizable || root.windowInfo.minimized) ?? false
        glyph: root.windowInfo.minimized ? "window" : "minimize"
        text: root.windowInfo.minimized ? Translations.t.restore : Translations.t.minimize
        shortcut: root.windowInfo.minimized ? "" : Shortcuts.of("window-minimize")
        onClicked: root.withId(root.windowInfo.minimized ? "window-focus" : "window-minimize")
    }
    Option {
        visible: root.windowInfo.maximizable ?? true
        glyph: root.windowInfo.maximized ? "unmaximize" : "maximize"
        text: root.windowInfo.maximized ? Translations.t.unmaximize : Translations.t.maximize
        shortcut: Shortcuts.of(root.windowInfo.maximized_to_edges ? "window-toggle-maximize-to-edges" : "window-toggle-maximize")
        onClicked: root.withFocus(root.windowInfo.maximized_to_edges
            ? "window-toggle-maximize-to-edges" : "window-toggle-maximize")
    }
    Option {
        glyph: root.windowInfo.fullscreen ? "exit-fullscreen" : "fullscreen"
        text: root.windowInfo.fullscreen ? Translations.t.exitFullscreen : Translations.t.fullscreen
        shortcut: Shortcuts.of("window-toggle-fullscreen")
        onClicked: root.withFocus("window-toggle-fullscreen")
    }
    Option {
        visible: root.workspace !== null && root.workspace.layout !== "stacking"
        glyph: root.windowInfo.floating ? "tile" : "float"
        text: root.windowInfo.floating ? Translations.t.tile : Translations.t.float
        shortcut: Shortcuts.of("window-toggle-floating")
        onClicked: root.withId("window-toggle-floating")
    }
    Option {
        glyph: root.windowInfo.fixed_resolution ? "fixed-resolution-off" : "fixed-resolution"
        text: root.windowInfo.fixed_resolution ? Translations.t.turnOffFixedResolution : Translations.t.fixedResolution
        shortcut: Shortcuts.of("window-toggle-fixed-resolution")
        onClicked: root.withFocus("window-toggle-fixed-resolution")
    }
    Line {}
    Text {
        x: 8
        height: 22
        verticalAlignment: Text.AlignVCenter
        text: Translations.t.moveToWorkspace
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Flow {
        width: root.contentWidth
        Repeater {
            model: Umbriel.workspaces.filter(e => e.output === root.windowInfo.output)
            ShellButton {
                required property var modelData
                text: modelData.name
                enabled: modelData.id !== root.windowInfo.workspace
                textColor: enabled ? Theme.text : Theme.accent
                onClicked: {
                    root.chosen();
                    root.withFocus("window-move-to-workspace-silent", { workspace: modelData.index, output: modelData.output });
                }
            }
        }
    }
    Line {}
    // It closes the menu by itself, and the launcher has to stay.
    ShellButton {
        width: root.contentWidth
        maxWidth: root.contentWidth
        glyph: "gear"
        text: Translations.t.windowRulesOfThis
        onClicked: Menus.openRules(root.windowInfo)
    }
    Option {
        readonly property string pinId: PinnedApps.idOf(root.windowInfo)
        visible: pinId !== ""
        glyph: "pin"
        text: PinnedApps.find(pinId) ? Translations.t.unpinApp : Translations.t.pinApp
        onClicked: PinnedApps.find(pinId) ? PinnedApps.unpin(pinId) : PinnedApps.pin(root.windowInfo)
    }
    Option {
        glyph: "close"
        text: Translations.t.close
        shortcut: Shortcuts.of("window-close")
        textColor: Theme.warning
        onClicked: root.withId("window-close")
    }
}
