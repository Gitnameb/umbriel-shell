import QtQuick
import Quickshell

// Bar clock: time and weekday on one side; day, month and year on the other. Click it to open the calendar.
Rectangle {
    id: root
    implicitWidth: row.implicitWidth + 16
    implicitHeight: 34
    radius: Theme.radius
    color: menu.visible || mouse.containsMouse ? Theme.highlight : "transparent"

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
        onClicked: Menus.toggle(menu)
    }
    BarMenu {
        id: menu
        anchorItem: root
        onVisibleChanged: calendar.reset()
        Calendar { id: calendar; today: clock.date }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Column {
            anchors.verticalCenter: parent.verticalCenter
            ClockText {
                anchors.right: parent.right
                text: root.part("HH:mm")
                lineHeight: 21
                font.pixelSize: 21
            }
            SmallText { anchors.right: parent.right; text: root.part("dddd") }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 28
            color: Qt.lighter(Theme.highlight, 1.4)
        }
        Column {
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
