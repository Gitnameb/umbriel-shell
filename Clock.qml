import QtQuick
import Quickshell

// Bar clock: time and weekday on one side; day, month and year on the other. Each part opens its own tab of the launcher: the clock and the calendar.
// On a birthday, the time is made of candles, and the weekday takes one of their colors.
// With a place in the settings, the weather is at the other side of the date, and opens its own tab.
Rectangle {
    id: root
    signal timeClicked()
    signal dateClicked()
    signal weatherClicked()
    // The part under the pointer, up to the lines: "time", "date", "weather", or empty. While something rings it is all one button, to stop it.
    readonly property string part: !mouse.containsMouse || Alarms.isRinging ? "" : mouse.mouseX < row.x + firstLine.x ? "time" : weather.visible && mouse.mouseX > row.x + lastLine.x ? "weather" : "date"
    readonly property bool overWeather: part === "weather"
    // The weather takes as much as the time, for the date to stay in the middle.
    // Whole pixels: the letters have decimals, and what comes after them would be blurred at some hours.
    readonly property real sideWidth: Math.ceil(Math.max(timeWidth, weather.visible ? conditions.width : 0))
    // Without the empty pixel that the letters leave at their right, for both sides of the line to look the same.
    readonly property real timeWidth: Math.max(isBirthday ? candles.width + 1 : time.implicitWidth, weekday.implicitWidth) - 1
    property bool launcherOpen: false
    readonly property var birthdays: GoogleCalendar.on(clock.date).filter(e => e.isBirthday).map(e => e.title)
    readonly property bool isBirthday: birthdays.length > 0
    readonly property var candleColors: ["#ff8fb1", "#7cc4ff", "#ffd166", "#8ee6a8"]

    implicitWidth: row.implicitWidth + 12
    implicitHeight: 34
    // From the top of the day to the base of the year.
    readonly property int textHeight: 29
    radius: Theme.radius
    color: "transparent"

    function told(format) {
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
        onClicked: {
            if (Alarms.isRinging) {
                Alarms.stop();
            } else if (root.part === "time") {
                root.timeClicked();
            } else if (root.part === "weather") {
                root.weatherClicked();
            } else {
                root.dateClicked();
            }
        }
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
    // While something rings, for whoever does not hear it.
    Rectangle {
        id: pulse
        anchors.fill: parent
        visible: Alarms.isRinging
        radius: root.radius
        color: Theme.accent
        opacity: 0
        SequentialAnimation {
            running: pulse.visible
            loops: Animation.Infinite
            NumberAnimation { target: pulse; property: "opacity"; from: 0; to: 0.75; duration: 450; easing.type: Easing.InOutSine }
            NumberAnimation { target: pulse; property: "opacity"; from: 0.75; to: 0; duration: 450; easing.type: Easing.InOutSine }
        }
    }
    Rectangle {
        readonly property real start: root.part === "time" ? 0 : row.x + (root.part === "date" ? firstLine : lastLine).x + 1
        readonly property real end: root.part === "time" ? row.x + firstLine.x : root.part === "date" && weather.visible ? row.x + lastLine.x : root.width
        visible: root.part !== ""
        x: start
        width: end - start
        height: parent.height
        color: Theme.highlight
        topLeftRadius: start === 0 ? root.radius : 0
        bottomLeftRadius: topLeftRadius
        topRightRadius: end === root.width ? root.radius : 0
        bottomRightRadius: topRightRadius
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
                text: root.told("HH:mm")
                font.pixelSize: 28
            }
            SmallText {
                id: weekday
                anchors { right: parent.right; rightMargin: -1 }
                base: root.textHeight
                text: root.told("dddd")
                // Lighter than the candle, as the letters are small.
                // The color of the candle cannot be read over a light panel.
                color: root.isBirthday && !Theme.isLight ? Qt.lighter(root.candleColors[2], 1.15) : Theme.mutedText
            }
        }
        Line { id: firstLine }
        Item {
            width: Math.ceil(Math.max(day.implicitWidth, month.implicitWidth, year.implicitWidth))
            height: root.textHeight
            ClockText { id: day; base: 10; text: root.told("d"); font.pixelSize: 13 }
            SmallText { id: month; base: 20; text: root.told("MMM") }
            SmallText { id: year; base: root.textHeight; text: root.told("yyyy") }
        }
        Line { id: lastLine; visible: weather.visible }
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
        visible: mouse.containsMouse && (Alarms.isRinging || root.isBirthday || root.overWeather) && !root.launcherOpen
        text: Alarms.isRinging ? Alarms.ringingTitle : root.overWeather ? Weather.now.text : root.birthdays.join(", ")
        detail: Alarms.isRinging ? Translations.t.clock.clickToStop : !root.overWeather ? "" : Weather.isDemo ? Translations.t.weather.demo : Weather.place.name
    }
}
