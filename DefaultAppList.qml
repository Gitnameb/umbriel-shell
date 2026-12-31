import QtQuick
import Quickshell

// Choice of the program for one of the kinds of DefaultApps.qml.
Column {
    id: root
    property string kind: ""
    readonly property var apps: DefaultApps.found[kind]?.apps ?? []
    spacing: 2

    Repeater {
        model: root.apps
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === root.apps.length - 1
            icon: Quickshell.iconPath(modelData.icon, "application-x-executable")
            title: modelData.name
            active: DefaultApps.chosen(root.kind)?.id === modelData.id
            endGlyph: active ? "check" : ""
            onClicked: DefaultApps.choose(root.kind, modelData.id)
        }
    }
}
