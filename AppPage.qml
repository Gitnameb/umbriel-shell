import QtQuick
import Quickshell
import Quickshell.Io

// What one application is allowed to do: how it tells things, whether it opens by itself, how its windows open and, if it is from Flatpak, what it
// can reach. Without a menu entry, only its notifications.
Column {
    id: root
    // The id of its entry, or the name that it signs its notifications with.
    property string appKey: ""
    readonly property var app: DesktopEntries.applications.values.find(a => a.id === appKey) ?? null
    readonly property var texts: Translations.t.apps
    readonly property var startup: Autostart.find(appKey)
    readonly property var sites: app?.categories.includes("WebBrowser") ? Notifications.sitesOf(appKey) : []
    readonly property var kinds: app ? DefaultApps.kinds.filter(kind => DefaultApps.found[kind]?.apps.some(a => a.id === `${appKey}.desktop`)) : []
    // What its windows are called: what an open one says, or what was written for them, or what its entry promises.
    readonly property string windowsId: [...Umbriel.windows.map(w => w.app_id), ...WindowRules.windows.map(r => r.app)]
        .find(id => id && Apps.ofWindow(id)?.id === appKey) ?? (app?.startupClass || appKey)
    // As app-permissions.py tells it.
    property var about: ({})
    signal rulesRequested(string windowsId)
    signal leaving()
    spacing: 10

    Component.onCompleted: {
        Autostart.read();
        DefaultApps.read();
    }
    onAppKeyChanged: {
        about = {};
        helper.ask(["show", appKey]);
    }
    Process {
        id: helper
        function ask(words) {
            command = [Quickshell.shellPath("app-permissions.py"), ...words];
            running = true;
        }
        stdout: StdioCollector { onStreamFinished: root.about = text ? JSON.parse(text) : root.about }
    }

    Item {
        width: parent.width
        height: 52
        Image {
            visible: root.app !== null
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            sourceSize: Qt.size(88, 88)
            source: root.app ? Icons.ofApp(root.app.icon) : ""
        }
        Glyph { visible: root.app === null; x: 14; anchors.verticalCenter: parent.verticalCenter; size: 28; name: "bell" }
        Column {
            x: 62
            width: buttons.x - x - 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                width: parent.width
                text: root.app?.name ?? root.appKey
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: 16; weight: Font.DemiBold }
            }
            Text {
                visible: text !== ""
                width: parent.width
                text: root.about.from === "flatpak" ? "Flatpak" : root.about.from === "deb" ? root.texts.fromDebian : ""
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
        }
        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
            spacing: 6
            component Button: PillButton {
                width: implicitTextWidth + 28
                height: 32
                radius: 16
                color: Theme.raise(Theme.highlight, isUnder ? 1.3 : 1)
            }
            Button {
                visible: root.app !== null
                text: Translations.t.open
                onClicked: {
                    Apps.open(root.app);
                    root.leaving();
                }
            }
            Button {
                visible: Apps.removable.includes(root.appKey)
                text: Translations.t.uninstall
                onClicked: {
                    Apps.removalRequested(root.app);
                    root.leaving();
                }
            }
        }
    }
    Column {
        width: parent.width
        spacing: 2
        ChoiceRow {
            width: parent.width
            last: root.sites.length === 0
            title: Translations.t.notifications
            options: Notifications.modes
            value: Notifications.modeOf(root.appKey)
            onChosen: value => Notifications.setMode(root.appKey, value)
        }
        // A page follows its browser until something else is chosen for it.
        Repeater {
            model: ScriptModel { values: root.sites }
            ChoiceRow {
                required property string modelData
                required property int index
                width: root.width
                first: false
                last: index === root.sites.length - 1
                title: modelData.replace(/^www\./, "")
                options: Notifications.modes
                value: Notifications.modeOfSite(modelData, root.appKey)
                onChosen: value => Notifications.setSiteMode(modelData, root.appKey, value)
            }
        }
    }
    Column {
        visible: root.app !== null
        width: parent.width
        spacing: 2
        ListRow {
            visible: root.startup !== null || !(root.app?.runInTerminal ?? true)
            width: parent.width
            last: false
            glyph: "play"
            title: root.texts.autostart
            hasSwitch: true
            checked: root.startup?.on ?? false
            onClicked: {
                if (root.startup) {
                    Autostart.toggle(root.startup);
                } else {
                    Autostart.run(["add", root.appKey]);
                }
            }
        }
        // There must be one: it is turned off by choosing another.
        Repeater {
            model: ScriptModel { values: root.kinds }
            ListRow {
                required property string modelData
                width: root.width
                first: false
                last: false
                glyph: ({ browser: "globe", files: "folder", editor: "pencil" })[modelData] ?? "open"
                title: root.texts.defaults[modelData]
                hasSwitch: true
                checked: DefaultApps.chosen(modelData)?.id === `${root.appKey}.desktop`
                enabled: !checked
                isPlain: true
                onClicked: DefaultApps.choose(modelData, `${root.appKey}.desktop`)
            }
        }
        ListRow {
            width: parent.width
            first: false
            glyph: "window"
            title: root.texts.windows
            status: WindowRules.of(root.windowsId, "") ? Translations.t.withRules : root.texts.windowsAbout
            endGlyph: "chevron-right"
            onClicked: root.rulesRequested(root.windowsId)
        }
    }
    Column {
        visible: root.about.can !== undefined
        width: parent.width
        spacing: 2
        component Permission: ListRow {
            property string what: ""
            width: parent.width
            hasSwitch: true
            checked: root.about.can?.[what] ?? false
            onClicked: {
                const wanted = !checked;
                // It shows at once, before it is written.
                root.about = Object.assign({}, root.about, { can: Object.assign({}, root.about.can, { [what]: wanted }) });
                helper.ask(["set", root.appKey, what, wanted ? "on" : "off"]);
            }
        }
        enabled: !helper.running
        Permission { what: "network"; last: false; glyph: "globe"; title: "Internet" }
        Permission { what: "files"; first: false; last: false; glyph: "folder"; title: root.texts.files; status: root.texts.filesAbout }
        Permission { what: "devices"; first: false; glyph: "camera"; title: root.texts.devices; status: root.texts.devicesAbout }
    }
    Hint {
        visible: root.app !== null && root.about.from !== undefined
        width: parent.width
        height: implicitHeight + 8
        text: !root.about.can ? root.texts.noWall : root.about.escapes ? root.texts.escapes : root.texts.nextTime
    }
}
