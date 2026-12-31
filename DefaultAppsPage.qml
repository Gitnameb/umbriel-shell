import QtQuick
import Quickshell

// Which program opens each thing.
Column {
    id: root
    signal chosen(string kind)
    spacing: 2
    Component.onCompleted: DefaultApps.read()

    Repeater {
        model: DefaultApps.kinds
        ListRow {
            required property string modelData
            required property int index
            readonly property var app: DefaultApps.chosen(modelData)
            width: root.width
            first: index === 0
            last: index === DefaultApps.kinds.length - 1
            icon: Quickshell.iconPath(app?.icon ?? "", "application-x-executable")
            title: Translations.t.defaultKinds[modelData]
            status: app?.name ?? (enabled ? "" : Translations.t.noneInstalled)
            enabled: (DefaultApps.found[modelData]?.apps.length ?? 1) > 0
            endGlyph: "chevron-right"
            onClicked: root.chosen(modelData)
        }
    }
}
