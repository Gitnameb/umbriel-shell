import QtQuick

// Settings of the shell and of Umbriel: a list of sections at the left, and the page of the chosen one at the right. With a single side, the
// page takes the place of the list.
FocusScope {
    id: root
    // Where the line between the two sides is; 0 when there is only one.
    property real splitAt: 0
    readonly property bool isSplit: splitAt > 0
    // No page is loaded while nobody sees it.
    property bool isOnDisplay: true
    // Key of the open page; empty for the list, or for the first page with two sides.
    property string page: ""
    readonly property string shownPage: page === "" && isSplit && isOnDisplay ? "appearance" : page
    // There is somewhere to go back to.
    readonly property bool isInside: isSplit ? "parent" in current : page !== ""
    // The one of the list that the page belongs to.
    readonly property string section: {
        let key = shownPage;
        while (pages[key]?.parent) {
            key = pages[key].parent;
        }
        return key;
    }
    // To hide the launcher for a moment, and to come back to a page.
    signal leaving()
    signal returning(string page)
    // "keys" are the options of Umbriel that a page changes, to read them and to go back to its configuration.
    readonly property var pages: ({
        appearance: { title: Translations.t.appearance },
        theme: { title: Translations.t.theme, parent: "appearance" },
        themeEditor: { title: Themes.current?.name ?? "", parent: "theme" },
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
            parent: "windows",
            keys: ["appearance.title_bar.mode", "appearance.title_bar.mod_held_blur", "appearance.title_bar.mod_held_delay_ms"],
            isChanged: Settings.titleBarOnFloating,
            restore: () => Settings.titleBarOnFloating = false
        },
        workspaces: { title: Translations.t.workspaces, keys: ["layout.mode", "workspace", "layout.master.max_tiled", "workspaces.back_and_forth", "hot_corners.top_left.enabled"] },
        windowRules: { title: Translations.t.windowRules, parent: "windows" },
        notifications: { title: Translations.t.notifications },
        googleCalendar: { title: "Google Calendar" },
        weather: { title: Translations.t.weather.name },
        pinnedApps: { title: Translations.t.pinnedApps, parent: "workspaces" },
        pinnedApp: { title: PinnedApps.name(PinnedApps.find(pinnedKey)), parent: "pinnedApps" },
        windowRule: { title: Apps.ofWindow(ruleApp)?.name ?? (ruleApp || ruleTitle), parent: rulesAreOfApp ? "app" : "windowRules" },
        screen: { title: Translations.t.screen, keys: Screens.keys },
        resolution: { title: Translations.t.resolution, parent: "screen" },
        refreshRate: { title: Translations.t.refreshRate, parent: "screen" },
        rotation: { title: Translations.t.rotation, parent: "screen" },
        lock: { title: Translations.t.lockScreen },
        lockAfter: { title: Translations.t.lockAutomatically, parent: "lock" },
        screenOffAfter: { title: Translations.t.turnOffScreen, parent: "lock" },
        suspendAfter: { title: Translations.t.suspendAutomatically, parent: "lock" },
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
        disks: { title: Translations.t.disks.title },
        network: { title: Translations.t.networkName },
        privateDns: { title: Translations.t.dns.name, parent: "network" },
        vpn: { title: "VPN", parent: "network" },
        disk: { title: Disks.nameOf(Disks.find(diskId)), parent: "disks" },
        drive: { title: Disks.driveName(Disks.driveOf(driveId)), parent: "disks" },
        diskFormat: {
            title: (Disks.target?.action === "part" ? Translations.t.disks.formatTitle : Translations.t.disks.prepareTitle).arg(Disks.target?.action === "part" ? Disks.nameOf(Disks.find(Disks.target.disk)) : Disks.driveName(Disks.target?.drive)),
            parent: "disks"
        },
        updates: { title: Translations.t.updates.name, parent: "about" },
        updatePackages: { title: Translations.t.updates.system, parent: "updates" },
        autostart: { title: Translations.t.autostart.name },
        autostartApp: { title: Autostart.find(autostartId)?.name ?? "", parent: "autostart" },
        autostartAdd: { title: Translations.t.autostart.add, parent: "autostart" },
        apps: { title: Translations.t.applications },
        app: { title: Translations.t.applications, parent: "apps" },
        defaultApps: { title: Translations.t.defaultApps },
        defaultApp: { title: Translations.t.defaultKinds[appKind] ?? "", parent: "defaultApps" },
        about: { title: Translations.t.about }
    })
    readonly property var sections: [
        [
            { name: "appearance", glyph: "palette", about: Translations.t.appearanceSection },
            { name: "bar", glyph: "bar", about: Translations.t.barSection },
            { name: "notifications", glyph: "bell", about: Translations.t.notificationsSection },
            { name: "googleCalendar", glyph: "calendar", about: Translations.t.googleCalendar.section },
            { name: "weather", glyph: "cloud", about: Translations.t.weather.section }
        ],
        [
            { name: "windows", glyph: "window", about: Translations.t.windowsSection },
            { name: "workspaces", glyph: "apps", about: Translations.t.workspacesSection }
        ],
        [
            { name: "screen", glyph: "computer", about: Translations.t.screenSection },
            { name: "lock", glyph: "lock", about: Translations.t.lockSection },
            { name: "mouse", glyph: "mouse", about: Translations.t.mouseSection },
            { name: "keyboard", glyph: "keyboard", about: Translations.t.keyboardSection },
            { name: "network", glyph: "globe", about: Translations.t.networkSection },
            { name: "disks", glyph: "disk", about: Translations.t.disks.section },
            { name: "apps", glyph: "apps", about: Translations.t.apps.section },
            { name: "defaultApps", glyph: "open", about: Translations.t.defaultAppsSection },
            { name: "autostart", glyph: "play", about: Translations.t.autostart.section },
            { name: "startup", glyph: "power", about: Translations.t.startup },
            { name: "about", glyph: "info" }
        ]
    ]
    readonly property var current: pages[shownPage] ?? {}

    // The windows that the page "windowRule" is about, as WindowRules.of() takes them.
    property string ruleApp: ""
    property string ruleTitle: ""
    // The title to choose; empty without a window to take it from.
    property string titleToChoose: ""
    // They were opened from the page of the application, to go back to it.
    property bool rulesAreOfApp: false
    function openRules(app, title, windowTitle, areOfApp = false) {
        rulesAreOfApp = areOfApp;
        ruleApp = app;
        ruleTitle = title;
        titleToChoose = windowTitle;
        openPage("windowRule");
    }
    // The one of the page "app".
    property string appKey: ""
    function openApp(key) {
        appKey = key;
        openPage("app");
    }
    // The one of the page "defaultApp".
    property string appKind: ""
    // The one of the page "autostartApp".
    property string autostartId: ""
    // The one of the page "disk".
    property string diskId: ""
    property string driveId: ""
    // The one of the page "vpn".
    property string vpnId: ""
    function openVpn(uuid) {
        vpnId = uuid;
        openPage("vpn");
    }
    function prepareDisk(target) {
        Disks.target = target;
        openPage("diskFormat");
    }
    // The one of the page "pinnedApp".
    property string pinnedKey: ""
    function openPinned(key) {
        pinnedKey = key;
        openPage("pinnedApp");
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
            if (isInside) {
                header.focusBack();
            }
        }
    }
    function back() {
        openPage(current.parent ?? "");
    }

    // Only the names: what each one has is at its side.
    ScrollColumn {
        visible: root.isSplit
        width: root.splitAt - 10
        maxHeight: parent.height
        Repeater {
            model: root.sections
            Column {
                id: names
                required property var modelData
                width: parent.width
                Repeater {
                    model: names.modelData
                    ShellButton {
                        required property var modelData
                        width: parent.width
                        maxWidth: width
                        implicitHeight: 31
                        focusable: true
                        glyph: modelData.glyph
                        text: root.pages[modelData.name].title
                        active: root.section === modelData.name
                        onClicked: root.openPage(modelData.name)
                    }
                }
            }
        }
    }
    PageHeader {
        id: header
        x: root.isSplit ? root.splitAt + 10 : 0
        width: parent.width - x
        title: root.current.title ?? Translations.t.settings
        canGoBack: root.isInside
        onBack: root.back()
        Loader {
            active: root.shownPage === "disks"
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            sourceComponent: DiskKey { maxWidth: header.width - (header.canGoBack ? 42 : 10) - 90 }
        }
    }
    ScrollColumn {
        id: scroll
        x: header.x
        y: 48
        width: parent.width - x
        maxHeight: parent.height - y

        // Pages only exist while open: together they took more memory than the rest of the launcher.
        component Page: Loader {
            property string name: ""
            property bool staysLoaded: false
            property bool wasOpen: false
            default property alias component: loader.sourceComponent
            id: loader
            readonly property bool isOpen: root.shownPage === name
            onIsOpenChanged: wasOpen = wasOpen || isOpen
            active: isOpen || staysLoaded && wasOpen
            visible: isOpen
            width: parent.width
        }
        Repeater {
            model: root.shownPage === "" ? root.sections : []
            Column {
                id: group
                required property var modelData
                width: parent.width
                spacing: 2
                Repeater {
                    model: group.modelData
                    ListRow {
                        required property var modelData
                        required property int index
                        width: parent.width
                        first: index === 0
                        last: index === group.modelData.length - 1
                        glyph: modelData.glyph
                        title: root.pages[modelData.name].title
                        status: modelData.about ?? ""
                        endGlyph: "chevron-right"
                        onClicked: root.openPage(modelData.name)
                    }
                }
            }
        }

        Page { name: "appearance"; AppearancePage { onPageRequested: page => root.openPage(page) } }
        Page { name: "theme"; ThemePage { onEditing: root.openPage("themeEditor") } }
        Page { name: "themeEditor"; ThemeEditor { onRemoved: root.back() } }
        // It waits for the folder to be chosen with the launcher hidden.
        Page { name: "wallpaper"; staysLoaded: true; WallpaperPage { onLeaving: root.leaving(); onReturning: root.returning("wallpaper") } }
        Page { name: "bar"; BarPage {} }
        Page { name: "windows"; WindowsPage { onPageRequested: page => root.openPage(page) } }
        Page { name: "windowButtons"; WindowButtonsPage {} }
        Page { name: "workspaces"; WorkspacesPage { onPinnedAppsRequested: root.openPage("pinnedApps") } }
        Page { name: "windowRules"; WindowRulesPage { onChosen: (app, title) => root.openRules(app, title, "") } }
        Page { name: "pinnedApps"; PinnedAppsPage { onChosen: key => root.openPinned(key) } }
        Page { name: "pinnedApp"; PinnedAppPage { pinKey: root.pinnedKey; onRemoved: root.back() } }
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
        Page {
            name: "suspendAfter"
            Column {
                spacing: 8
                MinutesList { width: parent.width; key: "suspendAfter"; times: [15, 30, 60, 120, 0]; current: Suspend.minutes }
                Hint { width: parent.width; height: implicitHeight + 8; text: Translations.t.autoSuspendAbout }
            }
        }
        Page { name: "mouse"; MousePage {} }
        Page { name: "keyboard"; KeyboardPage { onLayoutsRequested: root.openPage("layouts") } }
        Page { name: "layouts"; height: scroll.maxHeight; KeyboardSearch { onChosen: root.back() } }
        // It waits for the password with the launcher hidden.
        Page { name: "startup"; staysLoaded: true; StartupPage { onLeaving: root.leaving(); onReturning: root.returning("startup") } }
        Page {
            name: "autostart"
            AutostartPage {
                onChosen: id => {
                    root.autostartId = id;
                    root.openPage("autostartApp");
                }
                onAddRequested: root.openPage("autostartAdd")
                onPinnedAppsRequested: root.openPage("pinnedApps")
            }
        }
        Page {
            name: "disks"
            DisksPage {
                onChosen: id => {
                    root.diskId = id;
                    root.openPage("disk");
                }
                onDriveChosen: id => {
                    root.driveId = id;
                    root.openPage("drive");
                }
                onPrepareRequested: target => root.prepareDisk(target)
            }
        }
        Page { name: "disk"; DiskPage { diskId: root.diskId; onGone: root.back(); onFormatRequested: root.prepareDisk({ action: "part", disk: root.diskId }) } }
        Page { name: "drive"; DrivePage { driveId: root.driveId; onGone: root.back(); onPrepareRequested: target => root.prepareDisk(target) } }
        Page { name: "diskFormat"; DiskFormatPage { onGone: root.openPage("disks"); onFormatted: root.openPage("disks") } }
        // It waits for the file to be chosen with the launcher hidden.
        Page {
            name: "network"
            staysLoaded: true
            NetworkPage {
                onPageRequested: page => root.openPage(page)
                onVpnRequested: uuid => root.openVpn(uuid)
                onLeaving: root.leaving()
                onReturning: root.returning("network")
            }
        }
        Page { name: "privateDns"; PrivateDnsPage {} }
        Page { name: "vpn"; VpnPage { uuid: root.vpnId; onGone: root.openPage("network") } }
        Page { name: "updates"; UpdatesPage { onPackagesRequested: root.openPage("updatePackages") } }
        Page { name: "updatePackages"; UpdatePackagesPage {} }
        Page { name: "autostartApp"; AutostartAppPage { entryId: root.autostartId; onRemoved: root.back() } }
        Page { name: "autostartAdd"; height: scroll.maxHeight; AutostartSearch { onChosen: root.back() } }
        Page { name: "notifications"; NotificationsPage { onAppsRequested: root.openPage("apps") } }
        Page { name: "apps"; height: scroll.maxHeight; AppsPage { lastKey: root.appKey; onChosen: key => root.openApp(key) } }
        Page { name: "app"; AppPage { appKey: root.appKey; onLeaving: root.leaving(); onRulesRequested: id => root.openRules(id, "", "", true) } }
        Page { name: "googleCalendar"; GoogleCalendarPage { onLeaving: root.leaving() } }
        Page { name: "weather"; WeatherSettings {} }
        Page {
            name: "defaultApps"
            DefaultAppsPage {
                onChosen: kind => {
                    root.appKind = kind;
                    root.openPage("defaultApp");
                }
            }
        }
        Page { name: "defaultApp"; DefaultAppList { kind: root.appKind } }
        Page { name: "about"; AboutPage { onUpdatesRequested: root.openPage("updates") } }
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
