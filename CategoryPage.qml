import QtQuick
import Quickshell

// A category that someone added: its name, its icon and its applications.
Column {
    id: root
    property string categoryId: ""
    readonly property var category: Categories.own.find(c => c.id === categoryId) ?? null
    readonly property var apps: visible ? [...DesktopEntries.applications.values].sort((a, b) => a.name.localeCompare(b.name)) : []
    signal removed()
    spacing: 10

    EditRow {
        width: parent.width
        label: Translations.t.name
        value: root.category?.name ?? ""
        minimumLength: 1
        maximumLength: 24
        onEdited: text => Categories.change(root.categoryId, { name: text })
    }
    Rectangle {
        width: parent.width
        height: icons.height + 16
        radius: 14
        color: Theme.surface
        Flow {
            id: icons
            x: 10
            y: 8
            width: parent.width - 20
            spacing: 4
            Repeater {
                model: Categories.glyphs
                IconButton {
                    required property string modelData
                    glyph: modelData
                    tint: root.category?.glyph === modelData ? Theme.accent : Theme.mutedText
                    onClicked: Categories.change(root.categoryId, { glyph: modelData })
                }
            }
        }
    }
    ListRow {
        // It asks for a second click.
        property bool armed: false
        width: parent.width
        glyph: "trash"
        title: armed ? Translations.t.clickAgain : Translations.t.removeCategory
        status: Translations.t.removeCategoryAbout
        onVisibleChanged: armed = false
        onClicked: {
            if (!armed) {
                armed = true;
                return;
            }
            Categories.remove(root.categoryId);
            root.removed();
        }
    }
    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.applications }
        Repeater {
            model: ScriptModel { values: root.apps }
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === root.apps.length - 1
                icon: Quickshell.iconPath(modelData.icon, "application-x-executable")
                title: modelData.name
                hasSwitch: true
                checked: root.category?.apps.includes(modelData.id) ?? false
                onClicked: Categories.toggleApp(root.categoryId, modelData)
            }
        }
    }
}
