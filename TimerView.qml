import QtQuick
import QtQuick.Shapes
import Quickshell

// The timers, in the tab of the clock: the one on display, those that also run, and the times to start another one.
ScrollColumn {
    id: root
    readonly property var texts: Translations.t.clock
    readonly property var timers: Settings.timers
    property string chosenId: ""
    readonly property var timer: timers.find(t => t.id === chosenId) ?? timers[0] ?? null
    // Writing how long another one takes.
    property bool isWriting: false
    property int hours: 0
    property int minutes: 0
    property int seconds: 0
    readonly property int written: hours * 3600 + minutes * 60 + seconds

    function start(seconds) {
        if (seconds > 0) {
            chosenId = Alarms.startTimer(seconds);
            isWriting = false;
        }
    }
    function write() {
        [hours, minutes, seconds] = [0, 0, 0];
        isWriting = true;
        hourField.focusField();
    }
    function digits(seconds) {
        const [h, m, s] = [Math.floor(seconds / 3600), Math.floor(seconds / 60) % 60, seconds % 60].map(n => String(n).padStart(2, "0"));
        return h === "00" ? `${m}:${s}` : `${h}:${m}:${s}`;
    }
    SystemClock { id: clock; precision: SystemClock.Seconds; enabled: root.visible && root.timers.some(t => t.end > 0) }
    // Read again at each second.
    function remaining(timer) {
        return Alarms.leftOf(timer, Math.max(clock.date.getTime(), Date.now()));
    }

    Item {
        visible: root.timer !== null && !root.isWriting
        width: parent.width
        height: 290
        Shape {
            id: ring
            readonly property real part: root.timer ? root.remaining(root.timer) / root.timer.total : 0
            property real shown: part
            Behavior on shown { NumberAnimation { duration: 300 } }
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10
            width: 220
            height: 220
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 10
                strokeColor: Theme.surface
                fillColor: "transparent"
                PathAngleArc { centerX: 110; centerY: 110; radiusX: 104; radiusY: 104; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeWidth: 10
                capStyle: ShapePath.RoundCap
                strokeColor: root.timer?.end === 0 ? Theme.mutedText : Theme.accent
                fillColor: "transparent"
                PathAngleArc { centerX: 110; centerY: 110; radiusX: 104; radiusY: 104; startAngle: -90; sweepAngle: 360 * Math.min(1, ring.shown) }
            }
            Text {
                anchors.centerIn: parent
                text: root.timer ? root.digits(root.remaining(root.timer)) : ""
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: root.timer?.total >= 3600 ? 38 : 46; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 146
                text: root.timer ? root.texts.outOf.arg(Alarms.length(root.timer.total)) : ""
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
        }
        Row {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            spacing: 8
            PillButton { text: "+1 min"; onClicked: Alarms.addMinute(root.timer.id) }
            PillButton {
                width: 120
                isMain: true
                glyph: root.timer?.end === 0 ? "play" : "pause"
                text: root.timer?.end === 0 ? root.texts.resume : root.texts.pause
                onClicked: Alarms.pauseTimer(root.timer.id)
            }
            PillButton { text: root.texts.remove; onClicked: Alarms.removeTimer(root.timer.id) }
        }
    }
    // Hours, minutes and seconds.
    Column {
        visible: root.isWriting
        width: parent.width
        spacing: 14
        topPadding: 10
        bottomPadding: 6
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            component Named: Column {
                default property alias content: place.data
                property string name: ""
                spacing: 6
                Item { id: place; width: 92; height: 72 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.name; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 11 } }
            }
            Named { name: root.texts.hours; BigNumber { id: hourField; to: 23; value: root.hours; onChanged: value => root.hours = value; onAccepted: root.start(root.written) } }
            Named { name: root.texts.minutes; BigNumber { value: root.minutes; onChanged: value => root.minutes = value; onAccepted: root.start(root.written) } }
            Named { name: root.texts.seconds; BigNumber { isLast: true; value: root.seconds; onChanged: value => root.seconds = value; onAccepted: root.start(root.written) } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            PillButton { text: root.texts.cancel; onClicked: root.isWriting = false }
            PillButton { width: 120; isMain: true; glyph: "play"; text: root.texts.start; enabled: root.written > 0; onClicked: root.start(root.written) }
        }
    }
    FormChoices {
        first: true
        last: true
        label: root.timers.length > 0 ? root.texts.anotherTimer : root.texts.newTimer
        options: [...[300, 600, 900, 1500, 3600].map(s => ({ value: s, name: Alarms.length(s) })), { value: 0, name: root.texts.other }]
        onChosen: value => {
            if (value === 0) {
                root.write();
            } else {
                root.start(value);
            }
        }
    }
    Column {
        visible: root.timers.length > 1
        width: parent.width
        spacing: 2
        Repeater {
            model: root.timers.filter(t => t.id !== root.timer?.id)
            FormBox {
                required property var modelData
                required property int index
                first: index === 0
                last: index === root.timers.length - 2
                glyph: modelData.end === 0 ? "pause" : "clock"
                title: Alarms.length(modelData.total)
                value: root.digits(root.remaining(modelData))
                isPressable: true
                onClicked: {
                    root.chosenId = modelData.id;
                    root.isWriting = false;
                }
            }
        }
    }
}
