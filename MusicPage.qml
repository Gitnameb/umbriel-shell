import QtQuick
import Quickshell.Services.Mpris

// Tab of the launcher with what is playing, its lyrics or its picture, and its controls. With several programs, the others are below.
Item {
    id: root
    readonly property var player: Music.current
    readonly property var others: Music.players.filter(p => p !== player)
    readonly property bool hasLength: (player?.lengthSupported ?? false) && player.length > 0
    // Where it is being dragged to; it only goes there when let go.
    property real dragged: -1
    readonly property real position: dragged >= 0 ? dragged : hasLength ? Math.max(0, Math.min(1, player.position / player.length)) : 0

    function time(seconds) {
        const total = Math.max(0, Math.floor(seconds));
        const pad = n => String(n).padStart(2, "0");
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor(total / 60) % 60;
        return hours > 0 ? `${hours}:${pad(minutes)}:${pad(total % 60)}` : `${minutes}:${pad(total % 60)}`;
    }
    // Programs only tell the position when it jumps.
    Timer {
        running: root.visible && root.hasLength && root.player.isPlaying
        interval: 500
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player.positionChanged()
    }

    Text {
        x: 8
        height: 28
        verticalAlignment: Text.AlignVCenter
        text: Translations.t.music
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: 17 }
    }
    Text {
        visible: root.player === null
        anchors.centerIn: parent
        text: Translations.t.nothingPlaying
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    Column {
        visible: root.player !== null
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 14 - otherList.height / 2 }
        width: Math.min(parent.width, 400)
        spacing: 12

        Cover {
            readonly property int room: root.height - 200 - otherList.height
            visible: room >= 80 && !lyrics.visible
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(200, room)
            height: width
            radius: 18
            source: root.player?.trackArtUrl ?? ""
        }
        LyricsList {
            id: lyrics
            readonly property int room: root.height - 200 - otherList.height
            visible: root.visible && Lyrics.hasLines && room >= 80
            width: parent.width
            height: room - 6
        }
        Column {
            width: parent.width
            spacing: 3
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.player?.trackTitle ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: 16; weight: Font.DemiBold }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: [Music.artist(root.player), root.player?.trackAlbum].filter(t => t).join(" · ")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
        }
        Item {
            visible: root.hasLength
            width: parent.width
            height: 24
            component Time: Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            Time { text: root.time(root.position * (root.player?.length ?? 0)) }
            SliderTrack {
                anchors { left: parent.left; right: parent.right; leftMargin: 50; rightMargin: 50 }
                enabled: root.player?.canSeek ?? false
                value: root.position
                onMoved: newValue => root.dragged = newValue
                onReleased: {
                    root.player.position = root.dragged * root.player.length;
                    root.dragged = -1;
                }
            }
            Time { anchors.right: parent.right; text: root.time(root.player?.length ?? 0) }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            component Control: IconButton {
                property bool isOn: false
                anchors.verticalCenter: parent.verticalCenter
                opacity: enabled ? 1 : 0.35
                tint: isOn ? Theme.accent : Theme.text
            }
            Control {
                visible: root.player?.shuffleSupported ?? false
                glyph: "shuffle"
                isOn: root.player?.shuffle ?? false
                onClicked: root.player.shuffle = !isOn
            }
            Control { glyph: "previous"; enabled: root.player?.canGoPrevious ?? false; onClicked: Music.previous() }
            Rectangle {
                id: playButton
                readonly property bool isPlaying: root.player?.isPlaying ?? false
                width: 52
                height: 52
                radius: 18
                color: playMouse.containsMouse ? Qt.lighter(Theme.accent, 1.12) : Theme.accent
                border { width: activeFocus ? 2 : 0; color: Theme.text }
                activeFocusOnTab: true
                Keys.onPressed: event => KeyNav.handle(playButton, event, () => Music.toggle())
                Glyph { anchors.centerIn: parent; size: 24; name: playButton.isPlaying ? "pause" : "play"; color: Theme.background }
                MouseArea { id: playMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Music.toggle() }
            }
            Control { glyph: "next"; enabled: root.player?.canGoNext ?? false; onClicked: Music.next() }
            Control {
                readonly property int loop: root.player?.loopState ?? MprisLoopState.None
                visible: root.player?.loopSupported ?? false
                glyph: loop === MprisLoopState.Track ? "repeat-one" : "repeat"
                isOn: loop !== MprisLoopState.None
                onClicked: root.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist
                    : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }
    }
    Column {
        id: otherList
        anchors { bottom: parent.bottom; bottomMargin: 10; left: parent.left; right: parent.right }
        spacing: 2
        Repeater {
            // Those that fit.
            model: root.others.slice(0, root.height > 380 ? 2 : 0)
            ListRow {
                required property var modelData
                required property int index
                width: otherList.width
                first: index === 0
                last: index === Math.min(root.others.length, 2) - 1
                glyph: modelData.isPlaying ? "play" : "music"
                title: modelData.trackTitle
                status: Music.artist(modelData)
                onClicked: Music.current = modelData
            }
        }
    }
}
