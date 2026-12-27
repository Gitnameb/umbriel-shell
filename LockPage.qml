import QtQuick

// After how long without use the session is locked and the screens are turned off.
Column {
    id: root
    signal pageRequested(string page)
    spacing: 8

    function describe(minutes) {
        return minutes > 0 ? Translations.t.afterMinutes.arg(minutes) : Translations.t.never;
    }
    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            glyph: "lock"
            title: Translations.t.lockAutomatically
            status: root.describe(Settings.lockAfter)
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("lockAfter")
        }
        ListRow {
            width: parent.width
            first: false
            glyph: "computer"
            title: Translations.t.turnOffScreen
            status: root.describe(Settings.screenOffAfter)
            endGlyph: "chevron-right"
            onClicked: root.pageRequested("screenOffAfter")
        }
    }
    Hint { width: parent.width; height: implicitHeight + 8; text: Translations.t.autoLockAbout }
}
