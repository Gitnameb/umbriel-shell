import QtQuick

// What opens when the session starts.
Column {
    id: root
    readonly property var texts: Translations.t.autostart
    signal chosen(string id)
    signal addRequested()
    signal pinnedAppsRequested()
    spacing: 10
    Component.onCompleted: Autostart.read()

    Column {
        visible: Autostart.all.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: Autostart.all.length
            ListRow {
                required property int index
                readonly property var entry: Autostart.all[index] ?? {}
                readonly property bool hasFailed: Autostart.hasFailed(entry) ?? false
                width: root.width
                first: index === 0
                last: index === Autostart.all.length - 1
                icon: Icons.ofApp(entry.icon ?? "")
                title: entry.name ?? ""
                status: hasFailed ? "" : Autostart.status(entry)
                detail: hasFailed ? Autostart.status(entry) : ""
                detailColor: Theme.warning
                hasSwitch: true
                checked: entry.on ?? false
                hasOptions: true
                onClicked: Autostart.toggle(entry)
                onOptionsRequested: root.chosen(entry.id)
            }
        }
    }
    ListRow {
        width: parent.width
        glyph: "plus"
        title: root.texts.add
        onClicked: root.addRequested()
    }
    ListRow {
        width: parent.width
        glyph: "pin"
        title: Translations.t.pinnedApps
        status: !Settings.opensPinnedApps ? root.texts.off : PinnedApps.installed.length > 0 ? root.texts.pinned.arg(PinnedApps.installed.length) : ""
        endGlyph: "chevron-right"
        onClicked: root.pinnedAppsRequested()
    }
}
