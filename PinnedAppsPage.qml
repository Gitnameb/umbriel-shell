import QtQuick
import Quickshell

// The applications pinned in the bar. They are pinned from there.
Column {
    id: root
    signal chosen(string key)
    spacing: 10

    ListRow {
        width: parent.width
        title: Translations.t.openAtStart
        hasSwitch: true
        checked: Settings.opensPinnedApps
        onClicked: Settings.opensPinnedApps = !checked
    }
    Column {
        visible: PinnedApps.installed.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: PinnedApps.installed
            ListRow {
                required property var modelData
                required property int index
                readonly property var app: PinnedApps.entry(modelData.id)
                width: root.width
                first: index === 0
                last: index === PinnedApps.installed.length - 1
                icon: Quickshell.iconPath(app?.icon ?? "", "application-x-executable")
                title: PinnedApps.name(modelData)
                status: Translations.t.workspace.arg(modelData.workspace)
                endGlyph: "chevron-right"
                onClicked: root.chosen(modelData.key)
            }
        }
    }
    Hint { width: parent.width; height: implicitHeight + 20; text: Translations.t.pinnedAppsAbout }
}
