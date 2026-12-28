import QtQuick
import Quickshell

// Bar clock: time and weekday on one side; day, month and year on the other. The calendar is in the launcher.
Rectangle {
    id: root
    signal clicked()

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
            width: Math.max(time.implicitWidth, weekday.implicitWidth) - 1
            height: root.textHeight
            ClockText {
                id: time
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
            ClockText { id: day; base: 10; text: root.part("d"); font.pixelSize: 13 }
            SmallText { id: month; base: 20; text: root.part("MMM") }
            SmallText { id: year; base: root.textHeight; text: root.part("yyyy") }
        }
    }
}
