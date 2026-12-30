import QtQuick

// All the lyrics, following the song. Clicking on a line goes to it. The ones that are not synchronized are only to be read.
ListView {
    id: root
    property bool isFollowing: visible && Lyrics.hasLines
    onIsFollowingChanged: Lyrics.viewers += isFollowing ? 1 : -1
    Component.onDestruction: {
        if (isFollowing) {
            Lyrics.viewers--;
        }
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    SmoothWheel { list: root; onScrolled: browsing.restart() }
    model: Lyrics.lines
    // The current line stays in the middle, except for a while after looking for another one by hand.
    highlightRangeMode: ListView.NoHighlightRange
    readonly property real margin: Lyrics.isTimed ? height / 2 - 20 : 8
    header: Item { width: 1; height: root.margin }
    footer: Item { width: 1; height: root.margin }
    onMovementStarted: browsing.restart()
    onContentYChanged: {
        if (moving) {
            browsing.restart();
        }
    }
    Timer { id: browsing; interval: 4000; onTriggered: root.center(true) }
    Connections {
        target: Lyrics
        function onIndexChanged() { root.center(true); }
        // From the start, once the margins are the ones of the new song.
        function onLinesChanged() {
            Qt.callLater(() => {
                if (!Lyrics.isTimed) {
                    scrolling.stop();
                    root.positionViewAtBeginning();
                }
            });
        }
    }
    onCountChanged: Qt.callLater(center, false)
    onHeightChanged: Qt.callLater(center, false)
    onVisibleChanged: {
        browsing.stop();
        Qt.callLater(center, false);
    }

    function center(isSmooth) {
        if (!Lyrics.isTimed || !visible || count === 0 || browsing.running || moving) {
            return;
        }
        scrolling.stop();
        const from = contentY;
        positionViewAtIndex(Math.max(0, Lyrics.index), ListView.Center);
        if (isSmooth) {
            scrolling.to = contentY;
            contentY = from;
            scrolling.start();
        }
    }
    NumberAnimation { id: scrolling; target: root; property: "contentY"; duration: 350; easing.type: Easing.OutCubic }

    delegate: Item {
        id: entry
        required property var modelData
        required property int index
        readonly property bool isCurrent: index === Lyrics.index
        width: ListView.view.width
        height: entry.modelData[1] === "" && !Lyrics.isTimed ? 16 : words.implicitHeight + 14
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: mouse.containsMouse && Lyrics.isTimed && Lyrics.player?.canSeek ? Theme.surface : "transparent"
        }
        Text {
            id: words
            anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12; verticalCenter: parent.verticalCenter }
            horizontalAlignment: Settings.lyricsAlignment === "left" ? Text.AlignLeft : Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: entry.modelData[1] || (Lyrics.isTimed ? "♪" : "")
            textFormat: Text.PlainText
            color: entry.isCurrent ? Theme.accentText : Theme.text
            // What was sung is fainter than what comes.
            opacity: !Lyrics.isTimed ? 0.85 : entry.isCurrent ? 1 : entry.index < Lyrics.index ? 0.35 : 0.7
            font { family: Theme.fontFamily; pixelSize: 16; weight: entry.isCurrent ? Font.Bold : Font.DemiBold }
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Behavior on color { ColorAnimation { duration: 200 } }
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                browsing.stop();
                Lyrics.goTo(entry.index);
            }
        }
    }
}
