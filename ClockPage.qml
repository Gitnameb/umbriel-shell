import QtQuick
import Quickshell

// The clock of the launcher. At the right the time, or what makes an alarm, a timer or the stopwatch; at the left, the list of each: the
// cities, the alarms, the timers and the laps. With a single side, the list goes under.
Item {
    id: root
    // Where the line between the two sides is; 0 when there is only one.
    property real splitAt: 0
    readonly property bool isSplit: splitAt > 0
    readonly property var texts: Translations.t.clock
    property string page: "clock"
    readonly property var pages: ["clock", "alarms", "timers", "stopwatch"]
    property bool isAddingCity: false
    // Of its own: an alarm that is changed, another timer, or a city to look for.
    readonly property bool isInside: alarmForm.alarm !== null || isAddingCity || timers.isWriting

    function back() {
        alarmForm.open(null);
        isAddingCity = false;
        timers.isWriting = false;
    }
    function reset() {
        back();
    }
    // Something new for the list on display.
    function add() {
        if (page === "clock") {
            isAddingCity = true;
        } else if (page === "alarms") {
            alarmForm.open(null);
            alarmForm.focusField();
        } else {
            timers.write();
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: root.visible }

    Row {
        id: tabs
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
    ScrollColumn {
        id: main
        visible: root.isSplit || !root.isAddingCity
        x: root.isSplit ? root.splitAt + 10 : 0
        y: root.isSplit ? 0 : 42
        width: parent.width - x
        maxHeight: parent.height - y
        Item {
            visible: root.page === "clock"
            width: parent.width
            height: next.visible ? next.y + next.height : date.y + date.height
                    Text {
                        id: time
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 30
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
        }
        AlarmForm { id: alarmForm; visible: root.page === "alarms"; width: parent.width }
        TimerView { id: timers; visible: root.page === "timers"; width: parent.width }
        StopwatchView { id: stopwatch; visible: root.page === "stopwatch"; width: parent.width }
        Loader { active: !root.isSplit; visible: active; width: parent.width; sourceComponent: list }
    }
    ScrollColumn {
        visible: root.isSplit && !root.isAddingCity
        width: root.splitAt - 10
        // The heading stays while the list moves.
        y: 82
        maxHeight: parent.height - y
        Loader { active: root.isSplit; width: parent.width; sourceComponent: list }
    }
    Heading { visible: root.isSplit && !root.isAddingCity; y: 40; width: root.splitAt - 10 }

    component Heading: Item {
        height: 34
        Text {
            anchors.verticalCenter: parent.verticalCenter
            x: 8
            text: root.texts.lists[root.page]
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 15; weight: Font.DemiBold }
        }
        ShellButton {
            visible: root.page !== "stopwatch"
            anchors.right: parent.right
            implicitHeight: 34
            padding: 14
            focusable: true
            glyph: "plus"
            text: root.texts.adds[root.page] ?? ""
            color: hovered ? Theme.highlight : Theme.surface
            border { width: activeFocus ? 2 : 0; color: Theme.accent }
            onClicked: root.add()
        }
    }
    Component {
        id: list
        Column {
            spacing: 8
            Heading { visible: !root.isSplit; width: parent.width }
            ClockCities { visible: root.page === "clock"; width: parent.width; now: clock.date }
            AlarmList {
                visible: root.page === "alarms"
                width: parent.width
                chosenId: alarmForm.alarm?.id ?? ""
                onChosen: alarm => {
                    alarmForm.open(alarm);
                    main.contentY = 0;
                }
            }
            TimerList { visible: root.page === "timers"; width: parent.width; view: timers }
            LapList { visible: root.page === "stopwatch"; width: parent.width; view: stopwatch }
        }
    }

    Loader {
        active: root.isAddingCity
        y: 40
        width: root.isSplit ? root.splitAt - 10 : parent.width
        height: parent.height - y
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
}
