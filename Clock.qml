import QtQuick
import Quickshell

// Bar clock: time and weekday on one side; day, month and year on the other. The calendar is in the launcher.
// On a birthday, the time is made of candles, and the rest takes their colors.
// With a place in the settings, the weather is at the other side of the date, and opens its own tab.
Rectangle {
    id: root
    signal clicked()
    signal weatherClicked()
    readonly property bool overWeather: mouse.containsMouse && weather.visible && mouse.mouseX > row.x + weather.x - row.spacing
    // The weather takes as much as the time, for the date to stay in the middle.
    // Whole pixels: the letters have decimals, and what comes after them would be blurred at some hours.
    readonly property real sideWidth: Math.ceil(Math.max(timeWidth, weather.visible ? conditions.width : 0))
    // Without the empty pixel that the letters leave at their right, for both sides of the line to look the same.
    readonly property real timeWidth: Math.max(isBirthday ? candles.width + 1 : time.implicitWidth, weekday.implicitWidth) - 1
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

    component Line: Rectangle {
        width: 1
        height: root.textHeight
        color: Theme.raise(Theme.highlight, 1.4)
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.overWeather ? root.weatherClicked() : root.clicked()
        // A touchpad sends many small steps.
        property real turned: 0
        onWheel: event => {
            if (!Weather.isDemo || !root.overWeather) {
                event.accepted = false;
                return;
            }
            turned += event.angleDelta.y;
            const steps = Math.trunc(turned / 120);
            if (steps !== 0) {
                turned -= steps * 120;
                Weather.moveDemo(-steps);
            }
        }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6

        // The time starts level with the day, and the weekday ends level with the year.
        Item {
            width: root.sideWidth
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
        Line {}
        Item {
            width: Math.ceil(Math.max(day.implicitWidth, month.implicitWidth, year.implicitWidth))
            height: root.textHeight
            ClockText { id: day; base: 10; text: root.part("d"); color: root.festive(0, Theme.text); font.pixelSize: 13 }
            SmallText { id: month; base: 20; text: root.part("MMM"); color: root.festive(1, Theme.mutedText) }
            SmallText { id: year; base: root.textHeight; text: root.part("yyyy"); color: root.festive(3, Theme.mutedText) }
        }
        Line { visible: weather.visible }
        Item {
            id: weather
            visible: Weather.now !== null
            width: root.sideWidth
            height: root.textHeight
            Row {
                id: conditions
                anchors.centerIn: parent
                spacing: 6
                WeatherGlyph { anchors.verticalCenter: parent.verticalCenter; size: 25; name: Weather.now?.glyph ?? "" }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.now ? Weather.degrees(Weather.now.temperature) : ""
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: 19; weight: Font.DemiBold }
                }
            }
        }
    }
    Tooltip {
        anchorItem: root
        visible: mouse.containsMouse && (root.isBirthday || root.overWeather) && !root.launcherOpen
        text: root.overWeather ? Weather.now.text : root.birthdays.join(", ")
        detail: !root.overWeather ? "" : Weather.isDemo ? Translations.t.weather.demo : Weather.place.name
    }
}
