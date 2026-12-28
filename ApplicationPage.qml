import QtQuick

// What is chosen for the windows of an application.
Column {
    id: root
    property string appId: ""
    readonly property var chosen: WindowRules.apps[appId] ?? {}
    readonly property bool floats: chosen.opens === "floating" || (chosen.pinned ?? false)
    // An open one, to take its size.
    readonly property var openWindow: Umbriel.windows.find(w => w.app_id === appId && w.floating) ?? Umbriel.windows.find(w => w.app_id === appId) ?? null
    signal removed()
    spacing: 10

    function set(values) {
        WindowRules.set(appId, values);
    }
    function sizeText(width, height) {
        return `${width} × ${height}`;
    }

    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.whenItOpens }
        ChoiceRow {
            width: parent.width
            last: false
            title: Translations.t.opens
            value: root.chosen.opens
            options: [
                { value: undefined, glyph: "automatic", name: Translations.t.likeTheOthers },
                { value: "tiled", glyph: "tile", name: Translations.t.tiled },
                { value: "floating", glyph: "float", name: Translations.t.floating },
                { value: "maximized", glyph: "maximize", name: Translations.t.maximized },
                { value: "fullscreen", glyph: "fullscreen", name: Translations.t.fullscreen }
            ]
            // Only what makes sense with the new one is kept.
            onChosen: value => root.set(value === "floating" ? { opens: value }
                : { opens: value, pinned: undefined, position: undefined, width: undefined, height: undefined })
        }
        ChoiceRow {
            visible: root.floats
            width: parent.width
            first: false
            last: false
            title: Translations.t.barPosition
            value: root.chosen.position
            options: [
                { value: undefined, glyph: "automatic", name: Translations.t.likeTheOthers },
                { value: "center", glyph: "place-center", name: Translations.t.center },
                { value: "top_left", glyph: "place-top-left", name: Translations.t.topLeft },
                { value: "top_right", glyph: "place-top-right", name: Translations.t.topRight },
                { value: "bottom_left", glyph: "place-bottom-left", name: Translations.t.bottomLeft },
                { value: "bottom_right", glyph: "place-bottom-right", name: Translations.t.bottomRight }
            ]
            onChosen: value => root.set({ position: value })
        }
        ListRow {
            visible: root.floats
            enabled: checked || root.openWindow !== null
            width: parent.width
            first: false
            last: false
            title: Translations.t.keepSize
            status: checked ? root.sizeText(root.chosen.width, root.chosen.height)
                : root.openWindow ? Translations.t.sizeNow.arg(root.sizeText(root.openWindow.w, root.openWindow.h)) : Translations.t.openItToKeepSize
            hasSwitch: true
            checked: root.chosen.width !== undefined
            onClicked: root.set(checked ? { width: undefined, height: undefined } : { width: root.openWindow.w, height: root.openWindow.h })
        }
        ListRow {
            visible: root.floats || root.chosen.opens === undefined
            width: parent.width
            first: false
            last: !fixed.visible
            title: Translations.t.pinned
            status: Translations.t.pinnedAbout
            hasSwitch: true
            checked: root.chosen.pinned ?? false
            onClicked: root.set(checked ? { pinned: undefined } : { pinned: true, opens: "floating" })
        }
        ListRow {
            id: fixed
            visible: WindowRules.canFixResolution
            width: parent.width
            first: false
            title: Translations.t.fixedResolution
            status: Translations.t.fixedResolutionAbout
            hasSwitch: true
            checked: root.chosen.fixedResolution ?? false
            onClicked: root.set({ fixedResolution: checked ? undefined : true })
        }
    }
    QuickSlider {
        readonly property int most: Math.max(Settings.shownWorkspaces, ...Umbriel.workspaces.map(w => w.index))
        width: parent.width
        glyph: "apps"
        title: Translations.t.opensInWorkspace
        stepSize: 1 / most
        value: Math.min(1, (root.chosen.workspace ?? 0) / most)
        valueText: root.chosen.workspace ? Translations.t.workspace.arg(root.chosen.workspace) : Translations.t.currentWorkspace
        onMoved: newValue => root.set({ workspace: Math.round(newValue * most) || undefined })
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.always }
        ChoiceRow {
            width: parent.width
            last: false
            title: Translations.t.titleBar
            value: root.chosen.titleBar
            options: [
                { value: undefined, glyph: "automatic", name: Translations.t.likeTheOthers },
                { value: true, glyph: "title-bar", name: Translations.t.withBar },
                { value: false, glyph: "no-title-bar", name: Translations.t.withoutBar }
            ]
            onChosen: value => root.set({ titleBar: value })
        }
        ListRow {
            width: parent.width
            first: false
            title: Translations.t.hideInCaptures
            status: Translations.t.hideInCapturesAbout
            hasSwitch: true
            checked: root.chosen.hidden ?? false
            onClicked: root.set({ hidden: checked ? undefined : true })
        }
    }
    QuickSlider {
        readonly property real least: 0.3
        width: parent.width
        glyph: "transparency"
        title: Translations.t.opacity
        value: ((root.chosen.opacity ?? 1) - least) / (1 - least)
        stepSize: 0.05 / (1 - least)
        valueText: `${Math.round((root.chosen.opacity ?? 1) * 100)}%`
        onMoved: newValue => {
            const opacity = Math.round((least + newValue * (1 - least)) * 20) / 20;
            root.set({ opacity: opacity < 1 ? opacity : undefined });
        }
    }
    ListRow {
        visible: root.appId in WindowRules.apps
        width: parent.width
        glyph: "trash"
        title: Translations.t.removeRules
        onClicked: {
            WindowRules.remove(root.appId);
            root.removed();
        }
    }
}
