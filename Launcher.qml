import QtQuick
import Quickshell
import Quickshell.Wayland

// Launcher: tabs on the left, quick settings always on the right and session actions at the bottom.
PanelWindow {
    id: root

    readonly property var results: {
        const normalized = t => (t ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
        const query = normalized(searchField.text.trim());
        const score = a => {
            const name = normalized(a.name);
            return name.startsWith(query) ? 0
                : name.includes(query) ? 1
                : normalized(`${a.genericName} ${a.comment} ${a.keywords.join(" ")}`).includes(query) ? 2 : -1;
        };
        return DesktopEntries.applications.values
            // Searching looks in all of them.
            .filter(a => query !== "" || categories.chosen === "all" || Categories.has(categories.chosen, a))
            .map(a => ({ app: a, score: score(a) }))
            .filter(r => r.score >= 0)
            .sort((x, y) => x.score - y.score || x.app.name.localeCompare(y.app.name))
            .map(r => r.app);
    }

    // Key of the tab on display.
    property string tab: "apps"
    readonly property var tabs: [
        { key: "apps", glyph: "apps", name: Translations.t.applications },
        { key: "notifications", glyph: "bell", name: Translations.t.notifications },
        { key: "calendar", glyph: "calendar", name: Translations.t.calendar },
        ...(Weather.isOn ? [{ key: "weather", glyph: "weather-mostly", name: Translations.t.weather.name }] : []),
        { key: "clipboard", glyph: "clipboard", name: Translations.t.clipboard },
        { key: "music", glyph: "music", name: Translations.t.music },
        { key: "settings", glyph: "gear", name: Translations.t.settings }
    ]
    // The two sides are for the same thing, instead of having the quick settings in one.
    readonly property bool isSplit: ["calendar", "weather"].includes(tab)
    // Restart and shut down ask for a second click.
    property string confirming: ""
    onVisibleChanged: {
        ScreenKeyboard.covers += visible ? 1 : -1;
        confirming = "";
        quickSettings.page = "";
        settings.page = "";
        appMenu.visible = false;
        calendar.reset();
        weather.reset();
        searchField.forceActiveFocus();
        if (visible) {
            Brightness.read();
        }
    }
    Binding {
        target: Notifications
        property: "listOpen"
        value: root.visible && root.tab === "notifications"
    }
    Connections {
        target: BluetoothDevices
        function onAboutToAsk() { root.visible = false; }
    }
    Connections {
        target: Menus
        function onPageRequested(page) {
            root.show("apps");
            quickSettings.openPage(page, false);
        }
        function onRulesRequested(windowInfo) {
            root.show("settings");
            settings.openRules(windowInfo.app_id, WindowRules.titleFor(windowInfo), windowInfo.title);
        }
    }
    Connections {
        target: GoogleCalendar
        function onLeaving() { root.visible = false; }
    }
    Connections {
        target: Wifi
        function onAboutToAskPassword() { root.visible = false; }
    }

    function toggle(initialTab) {
        searchField.text = "";
        categories.chosen = "all";
        tab = tabs.some(t => t.key === initialTab) ? initialTab : "apps";
        appList.currentIndex = 0;
        visible = !visible;
    }
    // Opens it, or changes the tab if it is open.
    function show(key) {
        if (visible) {
            showTab(key);
        } else {
            toggle(key);
        }
    }
    // From a button of the bar: the one of the tab on display closes it.
    function request(key) {
        if (visible && tab === key) {
            visible = false;
        } else {
            show(key);
        }
    }
    function showTab(key) {
        tab = key;
        searchField.text = "";
        searchField.forceActiveFocus();
    }
    function launch(app) {
        if (!app) {
            return;
        }
        visible = false;
        Apps.open(app);
    }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    // Above the on-screen keyboard, to type in the search with it.
    margins.bottom: ScreenKeyboard.coveredHeight
    color: "transparent"
    BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
    PanelRegion { id: blurred; panel: panel }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell-launcher"

    // The bar keeps working while it is open.
    mask: Region {
        y: Settings.barIsOnTop ? panel.barSpace : 0
        width: root.width
        height: root.height - panel.barSpace
    }

    // With a menu of the bar open, the first click only closes the menu.
    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (Menus.justClosed === null) {
                root.visible = false;
            }
        }
    }
    MouseArea {
        z: 1
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: event => {
            Menus.close();
            event.accepted = false;
        }
    }

    Rectangle {
        id: panel
        // Next to the button that opens it. The window covers the bar too, unless the on-screen keyboard is over it.
        readonly property int barSpace: Settings.barIsOnTop || ScreenKeyboard.coveredHeight === 0 ? Theme.barHeight : 0
        x: 8
        y: Settings.barIsOnTop ? barSpace + 8 : root.height - height - barSpace - 8
        // Without space above the on-screen keyboard, only the search and its results stay.
        readonly property int available: root.height - barSpace - 16
        readonly property bool isCompact: available < Theme.launcherHeight
        width: isCompact ? Theme.launcherWidth - quickSettings.width - 28 : Theme.launcherWidth
        height: Math.min(Theme.launcherHeight, available)
        // Not rounder than the windows, or the corner of the one behind would show.
        radius: Theme.radius
        layer.enabled: Appearance.hasTextShadow
        layer.effect: TextShadow {}
        color: Theme.panel
        border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
        MouseArea { anchors.fill: parent }
        // When the focused element goes away or hides, the keyboard returns to the search.
        readonly property Item focusedItem: Window.activeFocusItem
        readonly property bool focusLost: !focusedItem || focusedItem === Window.contentItem || !focusedItem.visible
        onFocusLostChanged: {
            // Without the keyboard there is no focused element either, but it comes back on its own.
            Qt.callLater(() => {
                if (focusLost && Window.active) {
                    searchField.forceActiveFocus();
                }
            });
        }
        // Whatever the focused element does not handle.
        Keys.onEscapePressed: Menus.open !== null ? Menus.close() : appMenu.visible ? appMenu.visible = false : root.tab === "settings" && settings.page !== "" ? settings.back() : root.tab === "calendar" && calendar.isInside ? calendar.back() : quickSettings.visible && quickSettings.page !== "" ? quickSettings.back() : root.visible = false
        Keys.onPressed: event => {
            if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && event.modifiers & Qt.ControlModifier) {
                const step = event.key === Qt.Key_Tab ? 1 : root.tabs.length - 1;
                root.showTab(root.tabs[(root.tabs.findIndex(t => t.key === root.tab) + step) % root.tabs.length].key);
                event.accepted = true;
            }
        }

        // It keeps the keyboard in every tab: typing goes back to the applications.
        TextInput {
            id: searchField
            opacity: root.tab === "apps" ? 1 : 0
            anchors { top: parent.top; left: rail.right; right: divider.left; margins: 18 }
            focus: true
            activeFocusOnTab: true
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 17 }
            onTextChanged: {
                appMenu.visible = false;
                appList.currentIndex = 0;
                if (text !== "") {
                    root.tab = "apps";
                }
            }
            Keys.onPressed: event => {
                const step = { [Qt.Key_Left]: -1, [Qt.Key_PageUp]: -1, [Qt.Key_Right]: 1, [Qt.Key_PageDown]: 1 }[event.key];
                if (root.tab === "calendar" && step) {
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
                        calendar.moveDay(step);
                    } else {
                        calendar.move(step);
                    }
                    event.accepted = true;
                } else if (root.tab === "weather" && step) {
                    weather.move(step);
                    event.accepted = true;
                } else if (categories.visible && step) {
                    categories.move(step);
                    event.accepted = true;
                } else if (root.tab === "clipboard" && event.key === Qt.Key_Delete) {
                    clipboardList.removeCurrent();
                    event.accepted = true;
                }
            }
            Keys.onDownPressed: root.tab === "clipboard" ? clipboardList.move(1) : root.tab === "calendar" ? calendar.moveDay(7) : root.tab === "weather" ? weather.move(1) : appList.incrementCurrentIndex()
            Keys.onUpPressed: root.tab === "clipboard" ? clipboardList.move(-1) : root.tab === "calendar" ? calendar.moveDay(-7) : root.tab === "weather" ? weather.move(-1) : appList.decrementCurrentIndex()
            onAccepted: {
                if (root.tab === "apps") {
                    root.launch(root.results[appList.currentIndex]);
                } else if (root.tab === "calendar") {
                    calendar.add();
                } else if (root.tab === "clipboard") {
                    clipboardList.chooseCurrent();
                }
            }
            Text {
                visible: searchField.text === ""
                text: Translations.t.search
                color: Theme.mutedText
                font: searchField.font
            }
        }
        AppCategories {
            id: categories
            visible: Settings.showAppCategories && root.tab === "apps" && searchField.text === ""
            anchors { top: searchField.bottom; topMargin: 12; left: rail.right; right: divider.left; leftMargin: 10; rightMargin: 10 }
            onChosenChanged: {
                appList.currentIndex = 0;
                appList.positionViewAtBeginning();
            }
        }
        ListView {
            id: appList
            visible: root.tab === "apps"
            anchors {
                top: categories.visible ? categories.bottom : searchField.bottom; topMargin: categories.visible ? 8 : 14
                bottom: line.top; left: rail.right; right: divider.left; margins: 10
            }
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            SmoothWheel { list: appList }
            model: root.results
            highlightMoveDuration: 0
            delegate: ShellButton {
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 36
                maxWidth: width
                icon: Quickshell.iconPath(modelData.icon, "application-x-executable")
                dot: Notifications.unseenApps.includes(modelData.id)
                text: modelData.name
                active: ListView.isCurrentItem
                buttons: Qt.LeftButton | Qt.RightButton
                onClicked: event => {
                    if (event.button === Qt.RightButton) {
                        const place = mapToItem(appMenu, event.x, event.y);
                        appMenu.openAt(modelData, place.x, place.y);
                    } else {
                        root.launch(modelData);
                    }
                }
            }
        }

        NotificationList {
            visible: root.tab === "notifications"
            anchors { top: parent.top; bottom: line.top; bottomMargin: 0; left: rail.right; right: divider.left; margins: 10 }
            onOpened: root.visible = false
        }
        Calendar {
            id: calendar
            visible: root.tab === "calendar"
            anchors { top: parent.top; bottom: line.top; left: rail.right; right: panel.isCompact ? divider.left : parent.right; margins: 10 }
            splitAt: panel.isCompact ? 0 : divider.x - x
            onLeaving: root.visible = false
            onIsInsideChanged: {
                if (!isInside) {
                    searchField.forceActiveFocus();
                }
            }
            onLinkRequested: {
                root.showTab("settings");
                settings.openPage("googleCalendar");
            }
        }

        WeatherPage {
            id: weather
            visible: root.tab === "weather"
            anchors { top: parent.top; bottom: line.top; left: rail.right; right: panel.isCompact ? divider.left : parent.right; margins: 10 }
            splitAt: panel.isCompact ? 0 : divider.x - x
            onSettingsRequested: {
                root.showTab("settings");
                settings.openPage("weather");
            }
        }
        ClipboardList {
            id: clipboardList
            visible: root.tab === "clipboard"
            anchors { top: parent.top; bottom: line.top; left: rail.right; right: divider.left; margins: 10; bottomMargin: 0 }
            onChosen: root.visible = false
        }
        MusicPage {
            visible: root.tab === "music"
            anchors { top: parent.top; bottom: line.top; left: rail.right; right: divider.left; margins: 10; bottomMargin: 0 }
        }

        SettingsPanel {
            id: settings
            visible: root.tab === "settings"
            onLeaving: root.visible = false
            onReturning: page => {
                if (!root.visible) {
                    root.toggle("settings");
                    openPage(page);
                }
            }
            anchors { top: parent.top; bottom: line.top; left: rail.right; right: divider.left; margins: 10; bottomMargin: 0 }
        }

        Rectangle {
            id: divider
            anchors { top: parent.top; bottom: line.top; right: parent.right; rightMargin: panel.isCompact ? 0 : root.isSplit ? Math.round((panel.width - rail.width) / 2) : quickSettings.width + 28 }
            visible: !panel.isCompact
            width: 1
            color: Theme.highlight
        }
        QuickSettings {
            id: quickSettings
            onCloseRequested: root.visible = false
            anchors { top: parent.top; topMargin: 14; right: parent.right; rightMargin: 14 }
            open: root.visible
            visible: !panel.isCompact && !root.isSplit
        }

        Rectangle {
            id: line
            visible: !panel.isCompact
            anchors { bottom: panel.isCompact ? parent.bottom : sessionRow.top; bottomMargin: panel.isCompact ? 0 : 8; left: parent.left; right: parent.right }
            height: 1
            color: Theme.highlight
        }
        Row {
            id: sessionRow
            visible: !panel.isCompact
            anchors { bottom: parent.bottom; bottomMargin: 8; right: parent.right; rightMargin: 10 }
            spacing: 4
            ShellButton {
                id: lockButton
                focusable: true
                glyph: "lock"
                text: Translations.t.lock
                onClicked: { root.visible = false; Quickshell.execDetached([Quickshell.shellPath("lock.sh")]); }
                Tooltip { anchorItem: lockButton; visible: lockButton.hovered && shortcut !== ""; shortcut: Shortcuts.of("/lock.sh") }
            }
            ShellButton {
                id: logOutButton
                focusable: true
                glyph: "log-out"
                text: Translations.t.logOut
                // Umbriel already asks for confirmation.
                onClicked: { root.visible = false; Umbriel.action("session-quit"); }
                Tooltip { anchorItem: logOutButton; visible: logOutButton.hovered && shortcut !== ""; shortcut: Shortcuts.of("session-quit") }
            }
            Repeater {
                model: [
                    { command: "reboot", glyph: "restart", name: Translations.t.restart },
                    { command: "poweroff", glyph: "power", name: Translations.t.shutDown }
                ]
                ShellButton {
                    required property var modelData
                    readonly property bool armed: root.confirming === modelData.command
                    focusable: true
                    glyph: modelData.glyph
                    text: armed ? Translations.t.confirm.arg(modelData.name) : modelData.name
                    textColor: armed ? Theme.warning : Theme.text
                    onClicked: {
                        if (armed) {
                            Quickshell.execDetached(["systemctl", modelData.command]);
                        } else {
                            root.confirming = modelData.command;
                        }
                    }
                }
            }
        }
        // Last, so that Tab reaches the tiles first.
        Item {
            id: rail
            anchors { top: parent.top; bottom: line.top; left: parent.left }
            width: 52
            // Closer together when they do not fit, with the on-screen keyboard.
            readonly property real step: Math.min(46, (height - 14) / root.tabs.length)
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Theme.highlight }
            Repeater {
                model: root.tabs
                RailTab {
                    required property var modelData
                    required property int index
                    x: 6
                    // The settings, apart at the bottom.
                    y: modelData.key === "settings" ? rail.height - height - 10 : 10 + index * rail.step
                    height: Math.min(40, rail.step - 2)
                    glyph: modelData.glyph
                    name: modelData.name
                    shortcut: Shortcuts.of(modelData.key === "apps" ? "launcher toggle" : `launcher open ${modelData.key}`)
                    active: root.tab === modelData.key
                    count: modelData.key === "notifications" ? Notifications.unseen : 0
                    onClicked: root.showTab(modelData.key)
                }
            }
        }
    }

    // Apart from the panel, or the shadow of its text would also fall on it.
    PanelBorder { anchors.fill: panel; radius: panel.radius }
    AppMenu {
        id: appMenu
        anchors.fill: parent
        onLaunched: root.visible = false
    }
}
