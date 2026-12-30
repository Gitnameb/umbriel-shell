import QtQuick

// Which days of what repeats are changed or deleted.
Column {
    id: root
    // From the first day, those that follow are all.
    property bool hasFollowing: true
    // The repetitions themselves are not of one day alone.
    property bool hasOne: true
    property bool first: true
    property bool last: true
    readonly property var texts: Translations.t.googleCalendar.scope
    signal chosen(string scope)

    spacing: 2
    ListRow { visible: root.hasOne; width: parent.width; first: root.first; last: false; glyph: "calendar"; title: root.texts.one; status: root.texts.oneAbout; onClicked: root.chosen("one") }
    ListRow { visible: root.hasFollowing; width: parent.width; first: root.first && !root.hasOne; last: false; glyph: "next"; title: root.texts.following; status: root.texts.followingAbout; onClicked: root.chosen("following") }
    ListRow { width: parent.width; first: false; last: root.last; glyph: "repeat"; title: root.texts.all; status: root.texts.allAbout; onClicked: root.chosen("all") }
}
