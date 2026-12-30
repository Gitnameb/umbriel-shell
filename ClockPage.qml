import QtQuick
import Quickshell

// The clock of the launcher: the time here and in other cities, and at the other side the alarms, the timers and the stopwatch.
Item {
    id: root
    // Where the line between the two sides is; 0 when there is only one.
    property real splitAt: 0
    readonly property bool isSplit: splitAt > 0
    readonly property var texts: Translations.t.clock
    // "alarms", "timers", "stopwatch", or "cities" without two sides.
    property string page: "alarms"
    // Of its own: a new alarm, one that is changed, or a city to look for.
    property bool isEditing: false
    property var alarm: null
    property bool isAddingCity: false
    readonly property bool isInside: isEditing || isAddingCity || timers.isWriting
    readonly property var pages: ["alarms", "timers", "stopwatch", ...(isSplit ? [] : ["cities"])]

    function back() {
        isEditing = false;
        isAddingCity = false;
        timers.isWriting = false;
    }
    function reset() {
        back();
        if (!pages.includes(page)) {
            page = "alarms";
        }
    }
    function edit(alarm) {
        root.alarm = alarm;
        isEditing = true;
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }

    Item {
        id: here
        visible: root.isSplit && !root.isAddingCity
        width: root.splitAt - 10
        height: parent.height
        Text { x: 8; y: 2; text: root.texts.name; color: Theme.text; font { family: Theme.fontFamily; pixelSize: 17 } }
        Text {
            id: time
            anchors.horizontalCenter: parent.horizontalCenter
            y: 36
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 76; weight: Font.DemiBold }
        }
        Text {
            id: date
            anchors { horizontalCenter: parent.horizontalCenter; top: time.bottom }
            text: EventWords.capital(Qt.locale().toString(clock.date, Translations.dayFormat))
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Rectangle {
            id: next
            readonly property var alarm: Alarms.upcoming
            function text() {
                const when = Alarms.moment(alarm.when);
                const left = when - clock.date;
                const hour = alarm.when.slice(11);
                return root.texts.nextAlarm.arg(left < 86400000 ? `${hour}, ${Translations.t.googleCalendar.inMinutes.arg(Translations.duration(left / 1000)).toLowerCase()}` : `${Qt.locale().toString(when, "dddd")} ${hour}`);
            }
            visible: alarm !== null
            anchors { horizontalCenter: parent.horizontalCenter; top: date.bottom; topMargin: 12 }
            width: nextRow.width + 28
            height: 30
            radius: 15
            color: Theme.surface
            Row {
                id: nextRow
                anchors.centerIn: parent
                spacing: 8
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: "bell"; size: 14; color: Theme.mutedText }
                Text { text: next.alarm ? next.text() : ""; color: Theme.text; font { family: Theme.fontFamily; pixelSize: Theme.fontSize } }
            }
        }
        ScrollColumn {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            maxHeight: parent.height - 204
            ClockCities { width: parent.width; visible: here.visible && root.visible; now: clock.date; onAdding: root.isAddingCity = true }
        }
    }
    Loader {
        active: root.isAddingCity
        width: root.isSplit ? root.splitAt - 10 : parent.width
        height: parent.height
        sourceComponent: Item {
            PageHeader { id: header; width: parent.width; title: root.texts.addCity; canGoBack: true; onBack: root.back() }
            ScrollColumn {
                anchors.top: header.bottom
                anchors.topMargin: 6
                width: parent.width
                maxHeight: parent.height - y
                PlaceSearch {
                    width: parent.width
                    placeholder: EventWords.texts.searchCity
                    Component.onCompleted: focusField()
                    onChosen: place => {
                        if (place.zone && !Settings.cities.some(c => c.name === place.name && c.zone === place.zone)) {
                            Settings.cities = [...Settings.cities, { name: place.name, zone: place.zone }];
                        }
                        root.back();
                    }
                }
                Hint { width: parent.width; height: implicitHeight + 8; text: root.texts.cityPrivacy }
            }
        }
    }

    Item {
        id: side
        visible: root.isSplit || !root.isAddingCity
        x: root.isSplit ? root.splitAt + 10 : 0
        width: parent.width - x
        height: parent.height
        Row {
            visible: !root.isEditing
            y: -4
            spacing: 4
            Repeater {
                model: root.pages
                ShellButton {
                    required property string modelData
                    implicitHeight: 34
                    padding: 14
                    focusable: true
                    text: root.texts.pages[modelData]
                    active: root.page === modelData
                    border { width: activeFocus ? 2 : active ? 1 : 0; color: Theme.accent }
                    onClicked: {
                        root.back();
                        root.page = modelData;
                    }
                }
            }
        }
        IconButton { visible: root.page === "alarms" && !root.isEditing; anchors.right: parent.right; y: -4; glyph: "plus"; onClicked: root.edit(null) }
        AlarmList { visible: root.page === "alarms" && !root.isEditing; y: 42; width: parent.width; maxHeight: parent.height - y; onChosen: alarm => root.edit(alarm) }
        TimerView { id: timers; visible: root.page === "timers" && !root.isEditing; y: 42; width: parent.width; maxHeight: parent.height - y }
        StopwatchView { visible: root.page === "stopwatch" && !root.isEditing; y: 42; width: parent.width; height: parent.height - y }
        Loader {
            active: root.page === "cities"
            y: 42
            width: parent.width
            sourceComponent: ScrollColumn {
                maxHeight: side.height - 42
                ClockCities { width: parent.width; visible: side.visible && root.visible; now: clock.date; onAdding: root.isAddingCity = true }
            }
        }
        Loader {
            active: root.isEditing
            anchors { fill: parent; topMargin: -6 }
            sourceComponent: AlarmForm { alarm: root.alarm; onBack: root.back() }
        }
    }
}
