import QtQuick
import Quickshell

// Windows with something chosen for them. They are added from the windows themselves, so that there is nothing to guess.
Column {
    id: root
    signal chosen(string app, string title)
    spacing: 10

    Column {
        visible: WindowRules.windows.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: WindowRules.windows
            ListRow {
                required property var modelData
                required property int index
                readonly property var app: Apps.ofWindow(modelData.app)
                width: root.width
                first: index === 0
                last: index === WindowRules.windows.length - 1
                icon: Quickshell.iconPath(app?.icon ?? modelData.app, "application-x-executable")
                title: app?.name ?? (modelData.app || modelData.title)
                status: modelData.title ?? Translations.t.allItsWindows
                endGlyph: "chevron-right"
                onClicked: root.chosen(modelData.app, modelData.title ?? "")
            }
        }
    }
    Hint { width: parent.width; height: implicitHeight + 20; text: Translations.t.windowRulesAbout }
}
