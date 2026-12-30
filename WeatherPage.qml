import QtQuick
import Quickshell

// The weather in the launcher: the days on one side of its line, and the chosen one on the other.
Item {
    id: root
    // Where the line of the launcher is. With 0 there is no line, and only the days fit.
    property real splitAt: 0
    readonly property bool isSplit: splitAt > 0
    readonly property var texts: Translations.t.weather
    readonly property var days: Weather.days
    property string chosen: ""
    readonly property int index: Math.max(0, days.findIndex(entry => entry.day === chosen))
    readonly property var day: days[index] ?? null
    readonly property bool isToday: day !== null && day.day === Weather.today
    readonly property var now: isToday ? Weather.now : null
    // Today, the next ones; of another day, all of it.
    readonly property var hours: isToday ? Weather.hours.filter(entry => entry.time.slice(0, 13) >= Weather.hour).slice(0, 8)
        : day ? Weather.hours.filter(entry => entry.time.startsWith(day.day)).filter((_, i) => i % 3 === 0) : []
    // Where both sides end.
    readonly property real end: 44 + 7 * 56 + 6 * 2
    readonly property real partsAt: 212
    readonly property real partWidth: 47
    signal settingsRequested()

    function move(step) {
        chosen = days[Math.max(0, Math.min(days.length - 1, index + step))]?.day ?? "";
    }
    function reset() {
        chosen = "";
    }
    function named(day, format) {
        const name = Qt.locale().toString(new Date(`${day}T00:00`), format);
        return name[0].toUpperCase() + name.slice(1);
    }
    // "8 · Very high": the number alone says little to who does not know it.
    function level(value, limits, names) {
        return value === null ? "–" : `${value} · ${names[limits.filter(limit => value >= limit).length]}`;
    }
    // Only when it is something to care about.
    function tone(value, caution, warning) {
        return value >= warning ? Theme.warning : value >= caution ? Theme.caution : Theme.text;
    }
    readonly property var facts: {
        if (!day) {
            return [];
        }
        const all = Weather.hours.filter(entry => entry.time.startsWith(day.day));
        const humidity = now ? now.humidity : all.reduce((sum, entry) => sum + entry.humidity, 0) / Math.max(1, all.length);
        const air = Weather.airOn(day.day);
        const wind = now ? now.wind : Math.max(0, ...all.map(entry => entry.wind));
        return [
            { glyph: "umbrella", name: texts.rain, value: day.rain === null ? "–" : `${day.rain}%` },
            { glyph: "wind", name: texts.wind, value: Weather.speed(wind) },
            { glyph: "drop", name: texts.humidity, value: `${Math.round(humidity)}%` },
            { glyph: "weather-sun", name: texts.uv, value: level(day.uv === null ? null : Math.round(day.uv), [3, 6, 8, 11], texts.uvLevels), color: tone(Math.round(day.uv), 6, 11) },
            { glyph: "leaf", name: texts.air, value: level(air, [51, 101, 151, 201, 301], texts.airLevels), color: tone(air, 101, 151) },
            { glyph: "sunrise", name: texts.sun, value: `${day.sunrise} – ${day.sunset}` }
        ];
    }

    component Label: Text {
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    component Small: Label {
        color: Theme.mutedText
        font.pixelSize: 11
    }

    Item {
        id: header
        width: root.isSplit ? root.splitAt - 10 : root.width
        height: 28
        ShellButton {
            id: placeName
            focusable: true
            maxWidth: parent.width - status.width - 16
            text: Weather.place?.name ?? ""
            fontSize: 17
            onClicked: root.settingsRequested()
        }
        Small {
            id: status
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            // Only when it matters: half an hour is normal.
            text: Weather.isDemo ? root.texts.demo : Weather.hasFailed && !Weather.isBusy && Weather.forecast ? root.texts.updatedAgo.arg(Translations.duration(Weather.age / 1000)) : ""
        }
    }
    Hint {
        visible: root.days.length === 0
        y: 44
        width: header.width
        height: 80
        text: Weather.hasFailed && !Weather.isBusy ? root.texts.offline : root.texts.loading
    }
    Row {
        visible: root.days.length > 0
        x: root.partsAt
        y: 27
        Repeater {
            model: [root.texts.morning, root.texts.afternoon, root.texts.night]
            Small { required property string modelData; width: root.partWidth; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 10 }
        }
    }
    ScrollColumn {
        y: 44
        width: header.width
        maxHeight: root.height - y
        Column {
            width: parent.width
            spacing: 2
            Repeater {
                model: root.days
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isChosen: root.isSplit && index === root.index
                    width: parent.width
                    height: 56
                    color: isChosen || mouse.containsMouse ? Theme.highlight : Theme.surface
                    topLeftRadius: index === 0 ? 14 : 4
                    topRightRadius: topLeftRadius
                    bottomLeftRadius: index === root.days.length - 1 ? 14 : 4
                    bottomRightRadius: bottomLeftRadius
                    border { width: activeFocus ? 2 : 0; color: Theme.accent }
                    activeFocusOnTab: true
                    Keys.onPressed: event => KeyNav.handle(row, event, () => root.chosen = row.modelData.day)
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.chosen = row.modelData.day
                    }
                    Label {
                        anchors { left: parent.left; leftMargin: 16; right: symbol.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        text: row.modelData.day === Weather.today ? Translations.t.today : root.named(row.modelData.day, "dddd")
                        elide: Text.ElideRight
                        font.weight: row.isChosen ? Font.DemiBold : Font.Normal
                    }
                    WeatherGlyph {
                        id: symbol
                        x: 112
                        anchors.verticalCenter: parent.verticalCenter
                        size: 24
                        name: row.modelData.glyph
                    }
                    Small {
                        x: 144
                        anchors.verticalCenter: parent.verticalCenter
                        // The usual is not worth telling.
                        text: row.modelData.rain >= 10 ? `${row.modelData.rain}%` : ""
                    }
                    Label {
                        anchors { right: parts.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
                        text: Weather.degrees(row.modelData.low)
                        color: Theme.mutedText
                    }
                    Row {
                        id: parts
                        x: root.partsAt
                        anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: Weather.parts(row.modelData.day)
                            Column {
                                required property var modelData
                                width: root.partWidth
                                spacing: 1
                                opacity: modelData?.isOver ? 0.4 : 1
                                WeatherGlyph { anchors.horizontalCenter: parent.horizontalCenter; size: 20; name: parent.modelData?.glyph ?? "" }
                                Small { anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: 1; font.pixelSize: 10; text: parent.modelData ? Weather.degrees(parent.modelData.temperature) : "" }
                            }
                        }
                    }
                    Label {
                        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        text: Weather.degrees(row.modelData.high)
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    Item {
        visible: root.isSplit && root.day !== null
        x: root.splitAt + 10
        width: parent.width - x
        height: root.end
        Label {
            anchors { left: parent.left; leftMargin: 8; right: parent.right; verticalCenter: parent.top; verticalCenterOffset: 14 }
            text: !root.day ? "" : root.named(root.day.day, Translations.dayFormat)
            elide: Text.ElideRight
            font.weight: Font.DemiBold
        }
        Column {
            id: summary
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.top; verticalCenterOffset: (44 + hourly.y) / 2 }
            spacing: 4
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 18
                WeatherGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 84
                    name: root.now?.glyph ?? root.day?.glyph ?? ""
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.now ? Weather.degrees(root.now.temperature) : root.day ? Weather.degrees(root.day.high) : ""
                    font { pixelSize: 64; weight: Font.Medium }
                }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.now?.text ?? root.day?.text ?? ""
                font { pixelSize: 15; weight: Font.DemiBold }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.now ? root.texts.feels.arg(Weather.degrees(root.now.feels)) : root.day ? root.texts.lowest.arg(Weather.degrees(root.day.low)) : ""
                color: Theme.mutedText
            }
        }
        Rectangle {
            id: hourly
            anchors { bottom: details.top; bottomMargin: 2 }
            width: parent.width
            height: 100
            color: Theme.surface
            topLeftRadius: 14
            topRightRadius: 14
            bottomLeftRadius: 4
            bottomRightRadius: 4
            Row {
                anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                Repeater {
                    model: root.hours
                    Item {
                        required property var modelData
                        width: parent.width / 8
                        height: parent.height
                        Small { anchors.horizontalCenter: parent.horizontalCenter; y: 14; text: modelData.time.slice(11) }
                        WeatherGlyph { anchors.horizontalCenter: parent.horizontalCenter; y: 37; size: 24; name: modelData.glyph }
                        // Centered without its sign.
                        Label { anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: 2 } y: 70; text: Weather.degrees(modelData.temperature); font.weight: Font.DemiBold }
                    }
                }
            }
        }
        Rectangle {
            id: details
            anchors.bottom: parent.bottom
            width: parent.width
            height: 112
            color: Theme.surface
            topLeftRadius: 4
            topRightRadius: 4
            bottomLeftRadius: 14
            bottomRightRadius: 14
            Grid {
                columns: 3
                anchors { fill: parent; margins: 4 }
                Repeater {
                    model: root.facts
                    Item {
                        required property var modelData
                        width: parent.width / 3
                        height: parent.height / 2
                        Row {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 9
                            Glyph { anchors.verticalCenter: parent.verticalCenter; size: 20; name: modelData.glyph }
                            Column {
                                spacing: 3
                                Small { text: modelData.name }
                                Label { text: modelData.value; color: modelData.color ?? Theme.text; font { pixelSize: 12; weight: Font.DemiBold } }
                            }
                        }
                    }
                }
            }
        }
    }
}
