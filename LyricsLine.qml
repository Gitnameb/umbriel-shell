import QtQuick

// The line of the lyrics being sung, in the bar. Long ones go in two smaller rows. Without synchronizing, only an icon that opens them.
Item {
    id: root
    property int maximumWidth: 400
    // Also when hidden with the bar.
    property bool shown: true
    readonly property bool isShown: Settings.showLyrics && Lyrics.hasLines && maximumWidth >= 120
    readonly property bool isFollowing: isShown && shown
    readonly property string line: Lyrics.line
    // The two take turns: one leaves while the other comes in.
    property Line front: first
    property real radius: Theme.radius
    signal clicked()

    visible: isShown
    implicitWidth: Lyrics.isTimed ? Math.min(maximumWidth, front.fullWidth + 20) : 34
    // The background of the bar can follow it.
    Behavior on implicitWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    clip: true
    implicitHeight: 34
    onIsFollowingChanged: Lyrics.viewers += isFollowing ? 1 : -1
    Component.onCompleted: show()
    Component.onDestruction: {
        if (isFollowing) {
            Lyrics.viewers--;
        }
    }
    onLineChanged: show()

    function show() {
        front = front === first ? second : first;
        front.words = line;
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: mouse.containsMouse ? Theme.highlight : "transparent"
    }
    component Line: Text {
        id: text
        // Without words, such as before the first line, a note.
        property string words: ""
        readonly property bool isFront: root.front === this
        readonly property real fullWidth: Math.ceil(metrics.advanceWidth)
        readonly property bool isLong: fullWidth > root.maximumWidth - 20
        x: 10
        width: root.maximumWidth - 20
        height: root.height
        verticalAlignment: Text.AlignVCenter
        text: words || "♪"
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        maximumLineCount: isLong ? 2 : 1
        elide: Text.ElideRight
        lineHeight: isLong ? 0.95 : 1
        color: Lyrics.player?.isPlaying && words ? Theme.text : Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: isLong ? 11 : Theme.fontSize; weight: Font.Medium }
        opacity: isFront ? 1 : 0
        transform: Translate {
            y: text.isFront ? 0 : -6
            Behavior on y { enabled: text.isFront; NumberAnimation { from: 6; duration: 220; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: text.isFront ? 220 : 120 } }
        TextMetrics {
            id: metrics
            text: text.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.Medium }
        }
    }
    Line { id: first; visible: Lyrics.isTimed }
    Line { id: second; visible: Lyrics.isTimed }
    Glyph {
        visible: !Lyrics.isTimed
        anchors.centerIn: parent
        name: `align-${Settings.lyricsAlignment}`
        color: Lyrics.player?.isPlaying ? Theme.text : Theme.mutedText
    }
    Tooltip { anchorItem: root; visible: mouse.containsMouse && !Lyrics.isTimed; text: Translations.t.showLyrics }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
