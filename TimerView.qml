import QtQuick
import QtQuick.Shapes
import Quickshell

// The timers, in the tab of the clock: a ring with the one on display, or with the time to write for a new one, and those that also run.
ScrollColumn {
    id: root
    readonly property var texts: Translations.t.clock
    readonly property var timers: Settings.timers
    property string chosenId: ""
    readonly property var timer: timers.find(t => t.id === chosenId) ?? timers[0] ?? null
    // Another one, with some already there.
    property bool isWriting: false
    readonly property bool isNew: isWriting || timer === null
    property int hours: 0
    property int minutes: 5
    property int seconds: 0
    readonly property int written: hours * 3600 + minutes * 60 + seconds

    function start(seconds) {
        if (seconds > 0) {
            chosenId = Alarms.startTimer(seconds, isNew ? nameField.text.trim() : "");
            isWriting = false;
            nameField.focus = false;
        }
    }
    function write() {
        isWriting = true;
        hourField.focusField();
    }
    // The name of the one on display, without touching it while it is written.
    readonly property string namedId: isNew ? "" : timer.id
    onNamedIdChanged: nameField.text = isNew ? "" : timer.name ?? ""
    Component.onCompleted: nameField.text = isNew ? "" : timer.name ?? ""
    // The last one may end meanwhile, and then there is nothing to go back to.
    onTimersChanged: {
        if (timers.length === 0) {
            isWriting = false;
        }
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
        width: parent.width
        height: 302
        Shape {
            id: ring
            readonly property real part: root.isNew ? (root.written > 0 ? 1 : 0) : root.remaining(root.timer) / root.timer.total
            property real shown: part
            Behavior on shown { NumberAnimation { duration: 300 } }
            anchors.horizontalCenter: parent.horizontalCenter
            y: 2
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
                strokeColor: !root.isNew && root.timer.end === 0 ? Theme.mutedText : Theme.accent
                fillColor: "transparent"
                PathAngleArc { centerX: 110; centerY: 110; radiusX: 104; radiusY: 104; startAngle: -90; sweepAngle: 360 * Math.min(1, ring.shown) }
            }
            Text {
                visible: !root.isNew
                anchors.centerIn: parent
                text: root.timer ? root.digits(root.remaining(root.timer)) : ""
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: root.timer?.total >= 3600 ? 38 : 46; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Text {
                visible: !root.isNew
                anchors.horizontalCenter: parent.horizontalCenter
                y: 146
                text: root.timer ? root.texts.outOf.arg(Alarms.length(root.timer.total)) : ""
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            Row {
                visible: root.isNew
                anchors.horizontalCenter: parent.horizontalCenter
                y: 84
                component Named: Column {
                    default property alias content: place.data
                    property string name: ""
                    spacing: 4
                    Item { id: place; width: 54; height: 52 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.name; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 10 } }
                }
                component Digits: BigNumber { width: 54; height: 52; size: 36; isBare: true; onAccepted: root.start(root.written) }
                component Colon: Text { height: 52; verticalAlignment: Text.AlignVCenter; text: ":"; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 30; weight: Font.DemiBold } }
                Named { name: root.texts.hours; Digits { id: hourField; to: 23; value: root.hours; onChanged: value => root.hours = value } }
                Colon {}
                Named { name: root.texts.minutes; Digits { value: root.minutes; onChanged: value => root.minutes = value } }
                Colon {}
                Named { name: root.texts.seconds; Digits { isLast: true; value: root.seconds; onChanged: value => root.seconds = value } }
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 225
            width: 220
            height: 32
            radius: 16
            color: nameField.activeFocus || nameArea.containsMouse ? Theme.highlight : "transparent"
            border { width: nameField.activeFocus ? 2 : 0; color: Theme.accent }
            MouseArea { id: nameArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: nameField.forceActiveFocus() }
            TextInput {
                id: nameField
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                activeFocusOnTab: true
                clip: true
                selectByMouse: true
                maximumLength: 60
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                onTextEdited: {
                    if (!root.isNew) {
                        Alarms.renameTimer(root.timer.id, text);
                    }
                }
                onAccepted: root.isNew ? root.start(root.written) : focus = false
                Text {
                    visible: nameField.text === ""
                    anchors.centerIn: parent
                    text: root.texts.timerName
                    color: Theme.mutedText
                    font: nameField.font
                }
            }
        }
        Row {
            visible: root.isNew
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            spacing: 8
            PillButton { visible: root.isWriting; text: root.texts.cancel; onClicked: root.isWriting = false }
            PillButton { width: 120; isMain: true; glyph: "play"; text: root.texts.start; enabled: root.written > 0; onClicked: root.start(root.written) }
        }
        Row {
            visible: !root.isNew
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
    FormChoices {
        first: true
        last: true
        label: root.isNew ? root.texts.startNow : root.texts.anotherTimer
        options: [...[300, 600, 900, 1500, 3600].map(s => ({ value: s, name: Alarms.length(s) })), ...(root.isNew ? [] : [{ value: 0, name: root.texts.other }])]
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
                title: [modelData.name?.trim(), Alarms.length(modelData.total)].filter(part => part).join(" · ")
                value: root.digits(root.remaining(modelData))
                isPressable: true
                onClicked: {
                    // Last, as it makes the list again.
                    root.isWriting = false;
                    root.chosenId = modelData.id;
                }
            }
        }
    }
}
