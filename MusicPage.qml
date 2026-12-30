import QtQuick
import Quickshell.Services.Mpris

// Tab of the launcher with what is playing: its picture and its controls on one side of the line, and its lyrics on the other.
// With several programs, the others are below.
Item {
    id: root
    // Where the line of the launcher is. With 0 there is no line, and the lyrics do not fit.
    property real splitAt: 0
    readonly property bool isSplit: splitAt > 0
    readonly property real sideWidth: isSplit ? splitAt - 10 : width
    readonly property var player: Music.current
    readonly property var others: Music.players.filter(p => p !== player)
    readonly property bool isLive: Music.isLive
    property real livePlayed: 0
    readonly property bool hasLength: (player?.lengthSupported ?? false) && player.length > 0 && !isLive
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
    Timer {
        running: root.visible && root.isLive
        interval: 500
        repeat: true
        triggeredOnStart: true
        onTriggered: root.livePlayed = Music.liveSeconds()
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
        anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: 14 - otherList.height / 2 }
        x: Math.round((root.sideWidth - width) / 2)
        width: Math.min(root.sideWidth - 24, 400)
        spacing: 12

        Cover {
            readonly property int room: root.height - 226 - otherList.height
            visible: room >= 80
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(230, room)
            height: width
            radius: 18
            source: root.player?.trackArtUrl ?? ""
            isLive: root.isLive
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
        Text {
            visible: root.isLive
            width: parent.width
            height: 24
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            // Paused and over are the same for the browser.
            readonly property string status: root.player?.isPlaying ? Translations.t.live : Translations.t.stopped
            text: `${status} · ${root.time(root.livePlayed)}`
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 11; features: { "tnum": 1 } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            component Control: IconButton {
                anchors.verticalCenter: parent.verticalCenter
                opacity: enabled ? 1 : 0.35
            }
            MusicMode {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.player?.shuffleSupported ?? false
                glyph: "shuffle"
                player: root.player
                key: "shuffle"
                remoteKey: "Shuffle"
                read: answer => answer === "true"
                isOn: root.player?.shuffle ?? false
                onClicked: change(!isOn)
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
            MusicMode {
                anchors.verticalCenter: parent.verticalCenter
                readonly property int loop: root.player?.loopState ?? MprisLoopState.None
                visible: root.player?.loopSupported ?? false
                glyph: loop === MprisLoopState.Track ? "repeat-one" : "repeat"
                player: root.player
                key: "loopState"
                remoteKey: "LoopStatus"
                read: answer => ({ None: MprisLoopState.None, Track: MprisLoopState.Track, Playlist: MprisLoopState.Playlist })[answer]
                isOn: loop !== MprisLoopState.None
                onClicked: change(loop === MprisLoopState.None ? MprisLoopState.Playlist
                    : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None)
            }
        }
    }
    Column {
        id: otherList
        anchors { bottom: parent.bottom; bottomMargin: 10 }
        width: root.sideWidth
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
                glyph: modelData.isPlaying ? "play" : Music.isBroadcast(modelData) ? "live" : "music"
                title: modelData.trackTitle
                status: Music.artist(modelData)
                onClicked: Music.current = modelData
            }
        }
    }
    LyricsList {
        visible: root.visible && root.isSplit && Lyrics.hasLines
        x: root.splitAt + 10
        width: parent.width - x
        height: parent.height
    }
    Hint {
        visible: root.isSplit && root.player !== null && !Lyrics.hasLines && !Lyrics.isReading
        x: root.splitAt + 10
        width: parent.width - x
        height: parent.height
        text: Translations.t.noLyrics
    }
}
