import QtQuick

// Settings of the shell and of Umbriel: a list of sections, each one with its page.
FocusScope {
    id: root
    // Key of the open page; empty for the list.
    property string page: ""
    // To hide the launcher for a moment, and to come back to a page.
    signal leaving()
    signal returning(string page)
    // "keys" are the options of Umbriel that a page changes, to read them and to go back to its configuration.
    readonly property var pages: ({
        appearance: { title: Translations.t.appearance },
        theme: { title: Translations.t.theme, parent: "appearance" },
        wallpaper: { title: Translations.t.wallpaper },
        bar: { title: Translations.t.bar },
        windows: {
            title: Translations.t.windows,
            keys: ["layout.gap", "appearance.corner_radius", "appearance.border_width", "appearance.shadow.enabled",
                "animation.enabled", "layout.stacking.drop_zones"]
        },
        windowButtons: {
            title: Translations.t.windowButtons,
            keys: ["appearance.title_bar.mode", "appearance.title_bar.mod_held_blur", "appearance.title_bar.mod_held_delay_ms"]
        },
        workspaces: { title: Translations.t.workspaces, keys: ["layout.mode", "workspace", "workspaces.back_and_forth", "hot_corners.top_left.enabled"] },
        workspaceModes: { title: Translations.t.eachWorkspace, parent: "workspaces", keys: ["workspace"] },
        screen: { title: Translations.t.screen, keys: Screens.keys },
        resolution: { title: Translations.t.resolution, parent: "screen" },
        refreshRate: { title: Translations.t.refreshRate, parent: "screen" },
        rotation: { title: Translations.t.rotation, parent: "screen" },
        lock: { title: Translations.t.lockScreen },
        lockAfter: { title: Translations.t.lockAutomatically, parent: "lock" },
        screenOffAfter: { title: Translations.t.turnOffScreen, parent: "lock" },
        mouse: {
            title: Translations.t.mouse,
            keys: ["input.mouse.sensitivity", "input.mouse.accel_profile", "input.mouse.natural_scroll",
                "effects.preset.trail.kind", "effects.cursor", "input.focus.follows_mouse"]
        },
        keyboard: {
            title: Translations.t.keyboard,
            keys: ["input.keyboard.repeat_delay", "input.keyboard.repeat_rate", "input.keyboard.numlock_toggle"]
        },
        layouts: { title: Translations.t.addLayout, parent: "keyboard" },
        about: { title: Translations.t.about }
    })
    readonly property var current: pages[page] ?? {}

    function openPage(name) {
        const byKeyboard = activeFocus;
        page = name;
        scroll.contentY = 0;
        if (name === "screen") {
            Screens.read();
        } else {
            UmbrielSettings.read(current.keys ?? []);
        }
        if (byKeyboard) {
            header.focusBack();
        }
    }
    function back() {
        openPage(current.parent ?? "");
    }

    PageHeader {
        id: header
        width: parent.width
        title: root.current.title ?? Translations.t.settings
        canGoBack: root.page !== ""
        onBack: root.back()
    }
    ScrollColumn {
        id: scroll
        y: 48
        width: parent.width
        maxHeight: parent.height - y

        component Section: ListRow {
            property string name: ""
            width: parent.width
            title: root.pages[name]?.title ?? ""
            endGlyph: "chevron-right"
            onClicked: root.openPage(name)
        }
        Column {
            visible: root.page === ""
            width: parent.width
            spacing: 2
            Section { last: false; name: "appearance"; glyph: "palette"; status: Translations.t.appearanceSection }
            Section { first: false; last: false; name: "wallpaper"; glyph: "image" }
            Section { first: false; name: "bar"; glyph: "bar"; status: Translations.t.barSection }
        }
        Column {
            visible: root.page === ""
            width: parent.width
            spacing: 2
            Section { last: false; name: "windows"; glyph: "window"; status: Translations.t.windowsSection }
            Section { first: false; last: false; name: "windowButtons"; glyph: "window-buttons"; status: Translations.t.windowButtonsSection }
            Section { first: false; name: "workspaces"; glyph: "apps"; status: Translations.t.workspacesSection }
        }
        Column {
            visible: root.page === ""
            width: parent.width
            spacing: 2
            Section { last: false; name: "screen"; glyph: "computer"; status: Translations.t.screenSection }
            Section { first: false; last: false; name: "lock"; glyph: "lock"; status: Translations.t.lockSection }
            Section { first: false; last: false; name: "mouse"; glyph: "mouse"; status: Translations.t.mouseSection }
            Section { first: false; last: false; name: "keyboard"; glyph: "keyboard"; status: Translations.t.keyboardSection }
            Section { first: false; name: "about"; glyph: "info" }
        }

        AppearancePage { visible: root.page === "appearance"; width: parent.width; onPageRequested: page => root.openPage(page) }
        ThemePage { visible: root.page === "theme"; width: parent.width }
        WallpaperPage { visible: root.page === "wallpaper"; width: parent.width; onLeaving: root.leaving(); onReturning: root.returning("wallpaper") }
        BarPage { visible: root.page === "bar"; width: parent.width }
        WindowsPage { visible: root.page === "windows"; width: parent.width }
        WindowButtonsPage { visible: root.page === "windowButtons"; width: parent.width }
        WorkspacesPage { visible: root.page === "workspaces"; width: parent.width; onPageRequested: page => root.openPage(page) }
        WorkspaceModes { visible: root.page === "workspaceModes"; width: parent.width }
        ScreenPage { visible: root.page === "screen"; width: parent.width; onPageRequested: page => root.openPage(page) }
        ScreenModeList { visible: root.page === "resolution"; width: parent.width }
        ScreenModeList { visible: root.page === "refreshRate"; isRate: true; width: parent.width }
        ScreenRotationList { visible: root.page === "rotation"; width: parent.width }
        LockPage { visible: root.page === "lock"; width: parent.width; onPageRequested: page => root.openPage(page) }
        MinutesList { visible: root.page === "lockAfter"; width: parent.width; key: "lockAfter" }
        MinutesList { visible: root.page === "screenOffAfter"; width: parent.width; key: "screenOffAfter" }
        MousePage { visible: root.page === "mouse"; width: parent.width }
        KeyboardPage { visible: root.page === "keyboard"; width: parent.width; onLayoutsRequested: root.openPage("layouts") }
        KeyboardSearch { visible: root.page === "layouts"; width: parent.width; height: scroll.maxHeight; onChosen: root.back() }
        AboutPage { visible: root.page === "about"; width: parent.width }
        ListRow {
            visible: (root.current.keys ?? []).some(key => key in UmbrielSettings.chosen)
            width: parent.width
            glyph: "restart"
            title: Translations.t.restoreDefaults
            onClicked: UmbrielSettings.reset(root.current.keys)
        }
    }
}
