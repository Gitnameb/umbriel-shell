import QtQuick
import Quickshell

// The pinned applications, and which ones open by themselves. They are pinned from the launcher.
Column {
    id: root
    spacing: 10

    Column {
        visible: PinnedApps.all.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: PinnedApps.all
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === PinnedApps.all.length - 1
                icon: Quickshell.iconPath(modelData.app.icon, "application-x-executable")
                title: modelData.app.name
                status: Translations.t.openAtStart
                hasSwitch: true
                checked: modelData.opensAtStart
                hasOptions: true
                optionsGlyph: "close"
                onClicked: PinnedApps.setOpensAtStart(modelData.app, !checked)
                onOptionsRequested: PinnedApps.toggle(modelData.app)
            }
        }
    }
    Hint { width: parent.width; height: implicitHeight + 20; text: Translations.t.pinnedAppsAbout }
}
