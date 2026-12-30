pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Lyrics of what is playing, when it is a file of this computer that has them; see lyrics.py.
Singleton {
    id: root
    readonly property var player: Music.current
    readonly property string file: {
        const url = String(player?.metadata["xesam:url"] ?? "");
        return url.startsWith("file://") || url.startsWith("/") ? url : "";
    }
    // [[seconds, line], ...], with null instead of the seconds when they are not synchronized.
    property var lines: []
    readonly property bool hasLines: lines.length > 0
    readonly property bool isTimed: hasLines && lines[0][0] !== null
    readonly property alias isReading: reader.running
    // The one being sung; -1 before the first one.
    property int index: -1
    readonly property string line: lines[index]?.[1] ?? ""
    // How many places are showing them: without any, nothing has to be followed.
    property int viewers: 0
    readonly property bool isFollowing: viewers > 0 && isTimed && (player?.isPlaying ?? false)

    onFileChanged: {
        lines = [];
        index = -1;
        read();
    }
    onIsFollowingChanged: follow()
    onLinesChanged: follow()
    // Paused, nothing else would tell where the song is.
    onViewersChanged: follow()
    Connections {
        target: root.player
        function onPositionChanged() { root.follow(); }
    }

    function read() {
        if (!reader.running && file !== "") {
            reader.source = file;
            reader.running = true;
        }
    }
    function follow() {
        if (!isTimed || !player) {
            return;
        }
        // A bit ahead, as the line takes a moment to come in.
        const now = player.position + 0.15;
        const next = lines.findIndex(line => line[0] > now);
        index = next < 0 ? lines.length - 1 : next - 1;
        if (isFollowing) {
            // It looks again soon even if the next line is far, in case the song jumps without telling.
            const wait = next < 0 ? 1000 : (lines[next][0] - now) * 1000;
            clock.interval = Math.max(20, Math.min(1000, wait + 5));
            clock.restart();
        } else {
            clock.stop();
        }
    }
    function goTo(line) {
        if (isTimed && player?.canSeek && line in lines) {
            player.position = lines[line][0];
            follow();
        }
    }

    Timer { id: clock; onTriggered: root.follow() }
    Process {
        id: reader
        property string source: ""
        command: ["python3", "-B", Quickshell.shellPath("lyrics.py"), source]
        stdout: StdioCollector {
            onStreamFinished: {
                if (reader.source === root.file && text !== "") {
                    root.lines = JSON.parse(text);
                }
            }
        }
        // The song changed in the meantime.
        onExited: {
            if (source !== root.file) {
                root.read();
            }
        }
    }
}
