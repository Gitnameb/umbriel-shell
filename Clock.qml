import QtQuick
import Quickshell

// Bar clock: time and weekday on one side; day, month and year on the other. The calendar is in the launcher.
// On a birthday, the time is made of candles, and the rest takes their colors.
Rectangle {
    id: root
    signal clicked()
    property bool launcherOpen: false
    readonly property var birthdays: GoogleCalendar.on(clock.date).filter(e => e.isBirthday).map(e => e.title)
    readonly property bool isBirthday: birthdays.length > 0
    readonly property var candleColors: ["#ff8fb1", "#7cc4ff", "#ffd166", "#8ee6a8"]
    // Lighter than the candles, as the letters are small.
    function festive(index, usual) {
        return isBirthday ? Qt.lighter(candleColors[index], 1.15) : usual;
    }

    implicitWidth: row.implicitWidth + 12
    implicitHeight: 34
    // From the top of the day to the base of the year.
    readonly property int textHeight: 29
    radius: Theme.radius
    color: mouse.containsMouse ? Theme.highlight : "transparent"

    function part(format) {
        return Qt.locale().toString(clock.date, format).replace(".", "").toUpperCase();
    }

    // Each line is placed by its base: the height that a line takes by itself leaves more space than wanted.
    component ClockText: Text {
        property int base: 0
        anchors { baseline: parent?.top; baselineOffset: base }
        color: Theme.text
        font { family: Theme.fontFamily; weight: Font.DemiBold }
    }
    component SmallText: ClockText {
        color: Theme.mutedText
        font { pixelSize: 8; letterSpacing: 0.6 }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        // The time starts level with the day, and the weekday ends level with the year.
        Item {
            // Without the empty pixel that the letters leave at their right, for both sides of the line to look the same.
            width: Math.max(root.isBirthday ? candles.width + 1 : time.implicitWidth, weekday.implicitWidth) - 1
            height: root.textHeight
            Loader {
                id: candles
                active: root.isBirthday
                visible: active
                anchors.right: parent.right
                sourceComponent: CandleTime { text: time.text; colors: root.candleColors }
            }
            ClockText {
                id: time
                visible: !root.isBirthday
                anchors { right: parent.right; rightMargin: -1 }
                base: 21
                text: root.part("HH:mm")
                font.pixelSize: 28
            }
            SmallText {
                id: weekday
                anchors { right: parent.right; rightMargin: -1 }
                base: root.textHeight
                text: root.part("dddd")
                color: root.festive(2, Theme.mutedText)
            }
        }
        Rectangle {
            width: 1
            height: root.textHeight
            color: Theme.raise(Theme.highlight, 1.4)
        }
        Item {
            width: Math.max(day.implicitWidth, month.implicitWidth, year.implicitWidth)
            height: root.textHeight
            ClockText { id: day; base: 10; text: root.part("d"); color: root.festive(0, Theme.text); font.pixelSize: 13 }
            SmallText { id: month; base: 20; text: root.part("MMM"); color: root.festive(1, Theme.mutedText) }
            SmallText { id: year; base: root.textHeight; text: root.part("yyyy"); color: root.festive(3, Theme.mutedText) }
        }
    }
    Tooltip {
        anchorItem: root
        visible: mouse.containsMouse && root.isBirthday && !root.launcherOpen
        text: root.birthdays.join(", ")
    }
}
