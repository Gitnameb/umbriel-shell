import QtQuick

// Whether the launcher has categories, and which ones.
Column {
    id: root
    signal chosen(string id)
    spacing: 10

    ListRow {
        width: parent.width
        glyph: "apps"
        title: Translations.t.showCategories
        status: Translations.t.showCategoriesAbout
        hasSwitch: true
        checked: Settings.showAppCategories
        onClicked: Settings.showAppCategories = !checked
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.ownCategories }
        Repeater {
            model: Categories.own
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: false
                glyph: modelData.glyph
                title: modelData.name
                status: Translations.t.applicationCount(Categories.appsOf(modelData).length)
                endGlyph: "chevron-right"
                onClicked: root.chosen(modelData.id)
            }
        }
        ListRow {
            width: parent.width
            first: Categories.own.length === 0
            glyph: "plus"
            title: Translations.t.addCategory
            onClicked: root.chosen(Categories.add([]))
        }
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.standardCategories }
        Repeater {
            model: Categories.used
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === Categories.used.length - 1
                glyph: modelData.glyph
                title: modelData.name
                hasSwitch: true
                checked: !Categories.hidden.includes(modelData.id)
                onClicked: Categories.toggleHidden(modelData.id)
            }
        }
    }
}
