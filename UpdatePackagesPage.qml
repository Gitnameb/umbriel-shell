import QtQuick

// The packages of the system that have an update.
Column {
    id: root
    spacing: 2
    Repeater {
        model: Updates.systemRows.length
        ListRow {
            required property int index
            readonly property var entry: Updates.systemRows[index] ?? {}
            width: root.width
            first: index === 0
            last: index === Updates.systemRows.length - 1
            title: entry.name ?? ""
            status: entry.about ?? ""
            buttonText: Translations.t.updates.installOne
            canPress: Updates.canInstall
            onPressed: Updates.install({ apt: entry.packages })
        }
    }
}
