import QtQuick
import Quickshell.Io

// Button of a mode of the player, shuffle or repeat. Some players offer them always and do nothing when they do not want to,
// such as Spotify outside of a playlist, and Quickshell takes for granted what was asked for. So the player is asked what it
// really did, and if it was nothing the button is dimmed until the next song.
IconButton {
    id: root
    property var player: null
    property bool isOn: false
    // The one of the player in Quickshell, and how the program calls it.
    property string key: ""
    property string remoteKey: ""
    // From what the program answers to the value of Quickshell.
    property var read: answer => answer
    readonly property var value: player?.[key]
    readonly property string track: `${player?.dbusName} ${player?.metadata["mpris:trackid"] ?? ""} ${player?.trackTitle}`
    property bool isIgnored: false
    // What there was before the first of several presses in a row.
    property var before: undefined
    property var asked: undefined

    function change(newValue) {
        if (!patience.running && !question.running) {
            before = value;
        }
        asked = newValue;
        player[key] = newValue;
        patience.restart();
    }
    onTrackChanged: {
        patience.stop();
        question.running = false;
        isIgnored = false;
    }
    // It did it after all, or it was changed in the program.
    onValueChanged: isIgnored = false

    isChosen: isOn
    tint: isOn ? Theme.background : Theme.text
    // It can still be pressed, to try again.
    opacity: isIgnored ? 0.35 : 1

    Timer {
        id: patience
        interval: 1200
        onTriggered: {
            question.running = false;
            question.command = ["busctl", "--user", "get-property", root.player.dbusName, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", root.remoteKey];
            question.running = true;
        }
    }
    Process {
        id: question
        stdout: StdioCollector {
            onStreamFinished: {
                // b true, s "None"
                const answer = text.trim().match(/^\w "?(\w+)"?$/)?.[1];
                // Pressed again meanwhile, or no answer.
                if (patience.running || !root.player || answer === undefined) {
                    return;
                }
                const real = root.read(answer);
                if (real !== root.asked && real === root.before) {
                    root.player[root.key] = real;
                    root.isIgnored = true;
                }
            }
        }
    }
}
