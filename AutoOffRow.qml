import QtQuick

// After how long without use something is turned off. A click goes to the next time.
ListRow {
    id: root
    // The one of Settings.qml with the minutes; 0 is never.
    property string key: ""
    readonly property var times: [5, 15, 30, 60, 0]
    readonly property real minutes: Settings[key]

    title: Translations.t.turnOffUnused
    endText: minutes === 0 ? Translations.t.never : `${minutes} min`
    onClicked: Settings[key] = times[(times.indexOf(minutes) + 1) % times.length]
}
