import QtQuick

// Where the bar is, and what it shows.
Column {
    id: root
    spacing: 8

    Column {
        width: parent.width
        spacing: 2
        Caption { text: Translations.t.barPosition }
        component Side: ListRow {
            property string name: ""
            width: parent.width
            active: Settings.barPosition === name
            endGlyph: active ? "check" : ""
            onClicked: Settings.barPosition = name
        }
        Side { last: false; name: "top"; title: Translations.t.atTheTop }
        Side { first: false; name: "bottom"; title: Translations.t.atTheBottom }
    }
    Column {
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            title: Translations.t.autoHideBar
            hasSwitch: true
            checked: Settings.autoHideBar
            onClicked: Settings.autoHideBar = !checked
        }
        ListRow {
            width: parent.width
            first: false
            last: false
            title: Translations.t.showMusic
            hasSwitch: true
            checked: Settings.showMusic
            onClicked: Settings.showMusic = !checked
        }
        ListRow {
            width: parent.width
            first: false
            last: false
            title: Translations.t.showLyrics
            status: Translations.t.showLyricsAbout
            hasSwitch: true
            checked: Settings.showLyrics
            onClicked: Settings.showLyrics = !checked
        }
        ListRow {
            width: parent.width
            first: false
            last: !Battery.available
            title: Translations.t.showTraffic
            hasSwitch: true
            checked: Settings.showTraffic
            onClicked: Settings.showTraffic = !checked
        }
        ListRow {
            visible: Battery.available
            width: parent.width
            first: false
            title: Translations.t.showBatteryLevel
            hasSwitch: true
            checked: Settings.showBatteryLevel
            onClicked: Settings.showBatteryLevel = !checked
        }
    }
}
