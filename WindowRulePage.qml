import QtQuick

// What is chosen for the windows of an application, or only for those with a title.
Column {
    id: root
    property string app: ""
    property string title: ""
    property string titleToChoose: ""
    readonly property var chosen: WindowRules.of(app, title) ?? {}
    readonly property bool floats: chosen.opens === "floating" || (chosen.pinned ?? false)
    // An open one, to take its size.
    readonly property var openWindow: theirs.find(w => w.floating) ?? theirs[0] ?? null
    readonly property var theirs: Umbriel.windows.filter(w => w.app_id === app && (title === "" || w.title === title))
    signal titleChosen(string title)
    signal removed()
    spacing: 10

    function set(values) {
        WindowRules.set(app, title, values);
    }
    function sizeText(width, height) {
        return `${width} × ${height}`;
    }

    // Each one has its own rules.
    Column {
        visible: root.app !== "" && root.titleToChoose !== ""
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.appliesTo }
        ListRow {
            width: parent.width
            last: false
            title: Translations.t.allItsWindows
            status: WindowRules.of(root.app, "") ? Translations.t.withRules : ""
            active: root.title === ""
            endGlyph: active ? "check" : ""
            onClicked: root.titleChosen("")
        }
        ListRow {
            width: parent.width
            first: false
            title: Translations.t.onlyThisTitle
            status: root.titleToChoose
            active: root.title !== ""
            endGlyph: active ? "check" : ""
            onClicked: root.titleChosen(root.titleToChoose)
        }
    }
    Hint { visible: root.title !== ""; width: parent.width; height: implicitHeight; text: root.titleToChoose ? Translations.t.titleMustNotChange : root.title }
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
                : { opens: value, pinned: undefined, position: undefined, x: undefined, y: undefined, width: undefined, height: undefined })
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
                // Only from the button of the window.
                ...(root.chosen.position === "saved" ? [{ value: "saved", glyph: "save", name: Translations.t.savedPosition }] : []),
                { value: "center", glyph: "place-center", name: Translations.t.center },
                { value: "top_left", glyph: "place-top-left", name: Translations.t.topLeft },
                { value: "top_right", glyph: "place-top-right", name: Translations.t.topRight },
                { value: "bottom_left", glyph: "place-bottom-left", name: Translations.t.bottomLeft },
                { value: "bottom_right", glyph: "place-bottom-right", name: Translations.t.bottomRight }
            ]
            onChosen: value => root.set(value === "saved" ? {} : { position: value, x: undefined, y: undefined })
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
            last: !fixed.visible && !virtual.visible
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
            last: !virtual.visible
            title: Translations.t.fixedResolution
            status: Translations.t.fixedResolutionAbout
            hasSwitch: true
            checked: root.chosen.fixedResolution ?? false
            onClicked: root.set({ fixedResolution: checked ? undefined : true })
        }
        ListRow {
            id: virtual
            visible: VirtualScreen.isInstalled || checked
            width: parent.width
            first: false
            title: Translations.t.onVirtualScreen
            status: Translations.t.onVirtualScreenAbout
            hasSwitch: true
            checked: root.chosen.virtualScreen ?? false
            onClicked: root.set({ virtualScreen: checked ? undefined : true })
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
    OpacitySlider {
        width: parent.width
        opacityValue: root.chosen.opacity ?? Settings.windowOpacity
        // Solid is also a choice when the others are not.
        onChosen: newOpacity => root.set({ opacity: newOpacity < 1 || WindowRules.opacityRules.length > 0 ? newOpacity : undefined })
    }
    ListRow {
        visible: WindowRules.of(root.app, root.title) !== null
        width: parent.width
        glyph: "trash"
        title: Translations.t.removeRules
        onClicked: {
            WindowRules.remove(root.app, root.title);
            root.removed();
        }
    }
}
