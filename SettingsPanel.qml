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
        wallpaper: { title: Translations.t.wallpaper, parent: "appearance" },
        bar: { title: Translations.t.bar },
        windows: {
            title: Translations.t.windows,
            keys: ["layout.gap", "layout.first_float_size", "appearance.corner_radius", "appearance.border_width", "appearance.shadow.enabled",
                "animation.enabled", "layout.stacking.drop_zones"],
            isChanged: Settings.windowOpacity < 1 || Settings.unfocusedOpacity < 1,
            restore: () => {
                Settings.windowOpacity = 1;
                Settings.unfocusedOpacity = 1;
            }
        },
        windowButtons: {
            title: Translations.t.windowButtons,
            keys: ["appearance.title_bar.mode", "appearance.title_bar.mod_held_blur", "appearance.title_bar.mod_held_delay_ms"],
            isChanged: Settings.titleBarOnFloating,
            restore: () => Settings.titleBarOnFloating = false
        },
        workspaces: { title: Translations.t.workspaces, keys: ["layout.mode", "workspace", "layout.master.max_tiled", "workspaces.back_and_forth", "hot_corners.top_left.enabled"] },
        windowRules: { title: Translations.t.windowRules },
        categories: { title: Translations.t.launcher },
        googleCalendar: { title: "Google Calendar" },
        weather: { title: Translations.t.weather.name },
        pinnedApps: { title: Translations.t.pinnedApps, parent: "workspaces" },
        pinnedApp: { title: PinnedApps.name(PinnedApps.find(pinnedKey)), parent: "pinnedApps" },
        category: { title: Categories.own.find(c => c.id === categoryId)?.name ?? "", parent: "categories" },
        windowRule: { title: Apps.ofWindow(ruleApp)?.name ?? (ruleApp || ruleTitle), parent: "windowRules" },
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
        startup: { title: Translations.t.bootMenu },
        about: { title: Translations.t.about }
    })
    readonly property var current: pages[page] ?? {}

    // The windows that the page "windowRule" is about, as WindowRules.of() takes them.
    property string ruleApp: ""
    property string ruleTitle: ""
    // The title to choose; empty without a window to take it from.
    property string titleToChoose: ""
    function openRules(app, title, windowTitle) {
        ruleApp = app;
        ruleTitle = title;
        titleToChoose = windowTitle;
        openPage("windowRule");
    }
    // The one of the page "pinnedApp".
    property string pinnedKey: ""
    function openPinned(key) {
        pinnedKey = key;
        openPage("pinnedApp");
    }
    // The one of the page "category".
    property string categoryId: ""
    function openCategory(id) {
        categoryId = id;
        openPage("category");
    }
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

        // Pages only exist while open: together they took more memory than the rest of the launcher.
        component Page: Loader {
            property string name: ""
            property bool staysLoaded: false
            property bool wasOpen: false
            default property alias component: loader.sourceComponent
            id: loader
            readonly property bool isOpen: root.page === name
            onIsOpenChanged: wasOpen = wasOpen || isOpen
            active: isOpen || staysLoaded && wasOpen
            visible: isOpen
            width: parent.width
        }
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
            Section { first: false; last: false; name: "bar"; glyph: "bar"; status: Translations.t.barSection }
            Section { first: false; last: false; name: "categories"; glyph: "open"; status: Translations.t.categories }
            Section { first: false; last: false; name: "googleCalendar"; glyph: "calendar"; status: Translations.t.googleCalendar.section }
            Section { first: false; name: "weather"; glyph: "weather-mostly"; status: Translations.t.weather.section }
        }
        Column {
            visible: root.page === ""
            width: parent.width
            spacing: 2
            Section { last: false; name: "windows"; glyph: "window"; status: Translations.t.windowsSection }
            Section { first: false; last: false; name: "windowButtons"; glyph: "window-buttons"; status: Translations.t.windowButtonsSection }
            Section { first: false; last: false; name: "workspaces"; glyph: "apps"; status: Translations.t.workspacesSection }
            Section { first: false; name: "windowRules"; glyph: "gear"; status: Translations.t.windowRulesSection }
        }
        Column {
            visible: root.page === ""
            width: parent.width
            spacing: 2
            Section { last: false; name: "screen"; glyph: "computer"; status: Translations.t.screenSection }
            Section { first: false; last: false; name: "lock"; glyph: "lock"; status: Translations.t.lockSection }
            Section { first: false; last: false; name: "mouse"; glyph: "mouse"; status: Translations.t.mouseSection }
            Section { first: false; last: false; name: "keyboard"; glyph: "keyboard"; status: Translations.t.keyboardSection }
            Section { first: false; last: false; name: "startup"; glyph: "power"; status: Translations.t.startup }
            Section { first: false; name: "about"; glyph: "info" }
        }

        Page { name: "appearance"; AppearancePage { onPageRequested: page => root.openPage(page) } }
        Page { name: "theme"; ThemePage {} }
        // It waits for the folder to be chosen with the launcher hidden.
        Page { name: "wallpaper"; staysLoaded: true; WallpaperPage { onLeaving: root.leaving(); onReturning: root.returning("wallpaper") } }
        Page { name: "bar"; BarPage {} }
        Page { name: "windows"; WindowsPage {} }
        Page { name: "windowButtons"; WindowButtonsPage {} }
        Page { name: "workspaces"; WorkspacesPage { onPinnedAppsRequested: root.openPage("pinnedApps") } }
        Page { name: "windowRules"; WindowRulesPage { onChosen: (app, title) => root.openRules(app, title, "") } }
        Page { name: "categories"; CategoriesPage { onChosen: id => root.openCategory(id) } }
        Page { name: "pinnedApps"; PinnedAppsPage { onChosen: key => root.openPinned(key) } }
        Page { name: "pinnedApp"; PinnedAppPage { pinKey: root.pinnedKey; onRemoved: root.back() } }
        Page { name: "category"; CategoryPage { categoryId: root.categoryId; onRemoved: root.back() } }
        Page {
            name: "windowRule"
            WindowRulePage {
                app: root.ruleApp
                title: root.ruleTitle
                titleToChoose: root.titleToChoose
                onTitleChosen: title => root.ruleTitle = title
                onRemoved: root.back()
            }
        }
        Page { name: "screen"; ScreenPage { onPageRequested: page => root.openPage(page) } }
        Page { name: "resolution"; ScreenModeList {} }
        Page { name: "refreshRate"; ScreenModeList { isRate: true } }
        Page { name: "rotation"; ScreenRotationList {} }
        Page { name: "lock"; LockPage { onPageRequested: page => root.openPage(page) } }
        Page { name: "lockAfter"; MinutesList { key: "lockAfter" } }
        Page { name: "screenOffAfter"; MinutesList { key: "screenOffAfter" } }
        Page { name: "mouse"; MousePage {} }
        Page { name: "keyboard"; KeyboardPage { onLayoutsRequested: root.openPage("layouts") } }
        Page { name: "layouts"; height: scroll.maxHeight; KeyboardSearch { onChosen: root.back() } }
        // It waits for the password with the launcher hidden.
        Page { name: "startup"; staysLoaded: true; StartupPage { onLeaving: root.leaving(); onReturning: root.returning("startup") } }
        Page { name: "googleCalendar"; GoogleCalendarPage { onLeaving: root.leaving() } }
        Page { name: "weather"; WeatherSettings {} }
        Page { name: "about"; AboutPage {} }
        ListRow {
            visible: (root.current.isChanged ?? false) || (root.current.keys ?? []).some(key => key in UmbrielSettings.chosen)
            width: parent.width
            glyph: "restart"
            title: Translations.t.restoreDefaults
            onClicked: {
                UmbrielSettings.reset(root.current.keys);
                if (root.current.restore) {
                    root.current.restore();
                }
            }
        }
    }
}
