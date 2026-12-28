import QtQuick
import Quickshell

// Applications with something chosen for their windows. With `adding`, the open ones that have nothing yet.
Column {
    id: root
    property bool adding: false
    readonly property var appIds: adding
        ? [...new Set(Umbriel.windows.map(w => w.app_id))].filter(id => id && !(id in WindowRules.apps)) : Object.keys(WindowRules.apps)
    signal chosen(string appId)
    signal addRequested()
    signal categoriesRequested()
    spacing: 10

    Hint { visible: root.adding; width: parent.width; height: implicitHeight; text: Translations.t.addApplicationAbout }
    Column {
        visible: root.appIds.length > 0
        width: parent.width
        spacing: 2
        Repeater {
            model: root.appIds
            ListRow {
                required property string modelData
                required property int index
                readonly property var app: Apps.ofWindow(modelData)
                width: root.width
                first: index === 0
                last: index === root.appIds.length - 1
                icon: Quickshell.iconPath(app?.icon ?? modelData, "application-x-executable")
                title: app?.name ?? modelData
                endGlyph: root.adding ? "plus" : "chevron-right"
                onClicked: root.chosen(modelData)
            }
        }
    }
    ListRow {
        visible: !root.adding
        width: parent.width
        glyph: "plus"
        title: Translations.t.addApplication
        onClicked: root.addRequested()
    }
    ListRow {
        visible: !root.adding
        width: parent.width
        glyph: "apps"
        title: Translations.t.categories
        status: Settings.showAppCategories ? Translations.t.on : Translations.t.off
        endGlyph: "chevron-right"
        onClicked: root.categoriesRequested()
    }
}
