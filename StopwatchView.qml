import QtQuick

// The stopwatch, in the tab of the clock. It goes on with the launcher closed, and after leaving the session.
Item {
    id: root
    readonly property var texts: Translations.t.clock
    implicitHeight: buttons.y + buttons.height
    // { since, before, laps }: since when it runs, 0 while stopped; what it had counted by then, and the count of each lap, in thousandths.
    readonly property var watch: Object.assign({ since: 0, before: 0, laps: [] }, Settings.stopwatch)
    readonly property bool isRunning: watch.since > 0
    property real count: 0

    function read() {
        count = Math.max(0, watch.before + (watch.since > 0 ? Date.now() - watch.since : 0));
    }
    function change(changes) {
        Settings.stopwatch = Object.assign({}, watch, changes);
    }
    function toggle() {
        read();
        change({ since: isRunning ? 0 : Date.now(), before: count });
    }
    function two(number) {
        return String(Math.floor(number)).padStart(2, "0");
    }
    function whole(count) {
        const hours = Math.floor(count / 3600000);
        return `${hours > 0 ? `${hours}:` : ""}${two(count / 60000 % 60)}:${two(count / 1000 % 60)}`;
    }
    function rest(count) {
        return `.${two(count % 1000 / 10)}`;
    }
    onWatchChanged: read()
    onVisibleChanged: read()
    Component.onCompleted: read()
    Timer { interval: 33; repeat: true; running: root.isRunning && root.visible; onTriggered: root.read() }

    Row {
        id: digits
        anchors.horizontalCenter: parent.horizontalCenter
        y: 16
        Text { id: main; text: root.whole(root.count); color: Theme.text; font { family: Theme.fontFamily; pixelSize: 64; weight: Font.DemiBold; features: { "tnum": 1 } } }
        Text { anchors.baseline: main.baseline; text: root.rest(root.count); color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 32; weight: Font.DemiBold; features: { "tnum": 1 } } }
    }
    Row {
        id: buttons
        anchors { horizontalCenter: parent.horizontalCenter; top: digits.bottom; topMargin: 16 }
        spacing: 8
        PillButton {
            text: root.texts.lap
            enabled: root.isRunning
            onClicked: {
                root.read();
                root.change({ laps: [...root.watch.laps, root.count] });
            }
        }
        PillButton {
            width: 120
            isMain: true
            glyph: root.isRunning ? "pause" : "play"
            text: root.isRunning ? root.texts.pause : root.count > 0 ? root.texts.resume : root.texts.start
            onClicked: root.toggle()
        }
        PillButton { text: root.texts.reset; enabled: root.count > 0; onClicked: Settings.stopwatch = {} }
    }
}
