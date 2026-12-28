import QtQuick
import Quickshell

// Bar clock: time and weekday on one side; day, month and year on the other. The calendar is in the launcher.
Rectangle {
    id: root
    signal clicked()

    implicitWidth: row.implicitWidth + 16
    implicitHeight: 34
    radius: Theme.radius
    color: mouse.containsMouse ? Theme.highlight : "transparent"

    function part(format) {
        return Qt.locale().toString(clock.date, format).replace(".", "").toUpperCase();
    }

    component ClockText: Text {
        lineHeightMode: Text.FixedHeight
        color: Theme.text
        font { family: Theme.fontFamily; weight: Font.DemiBold }
    }
    component SmallText: ClockText {
        lineHeight: 9
        color: Theme.mutedText
        font { pixelSize: 8; letterSpacing: 1 }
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
        spacing: 8

        // As tall as the date: the time starts level with the day, and the weekday ends level with the year.
        Item {
            anchors.verticalCenter: parent.verticalCenter
            // Without the empty pixel that the letters leave at their right, for both sides of the line to look the same.
            width: Math.max(time.implicitWidth, weekday.implicitWidth) - 1
            height: date.height
            Text {
                id: time
                anchors { right: parent.right; rightMargin: -1; baseline: parent.top; baselineOffset: 23 }
                text: root.part("HH:mm")
                color: Theme.text
                font { family: Theme.fontFamily; weight: Font.DemiBold; pixelSize: 28 }
            }
            SmallText {
                id: weekday
                anchors { right: parent.right; rightMargin: -1; bottom: parent.bottom }
                text: root.part("dddd")
            }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 28
            color: Theme.raise(Theme.highlight, 1.4)
        }
        Column {
            id: date
            anchors.verticalCenter: parent.verticalCenter
            ClockText {
                text: root.part("d")
                lineHeight: 13
                font.pixelSize: 13
            }
            SmallText { text: root.part("MMM") }
            SmallText { text: root.part("yyyy") }
        }
    }
}
