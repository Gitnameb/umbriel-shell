import QtQuick

// The packages of the system that have an update.
Column {
    id: root
    spacing: 2
    Repeater {
        model: Updates.system.length
        ListRow {
            required property int index
            readonly property var entry: Updates.system[index] ?? {}
            width: root.width
            first: index === 0
            last: index === Updates.system.length - 1
            title: entry.package ?? ""
            status: `${entry.from}  →  ${entry.to}`
        }
    }
}
