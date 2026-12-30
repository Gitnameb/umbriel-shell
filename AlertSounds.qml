pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire

// What the shell itself plays: the notifications, if they are wanted, and the alarms. Both have the volume that WirePlumber keeps for the
// notifications of any application. It is a part of the one of the computer: louder than it could hurt with headphones.
Singleton {
    id: root
    readonly property string folder: "/usr/share/sounds/freedesktop/stereo"
    // Of the notifications. Their names are in Translations.qml.
    readonly property var tones: ["message-new-instant", "message", "bell", "complete"]
    property real lastTime: 0

    // The same key as pipewire-pulse, for the mixers that show the volume of the notifications.
    readonly property string volumeKey: "restore.stream.Output/Audio.media.role:Notification"
    // As in the sliders, which go by what is heard. Without one of its own, all of the volume of the computer.
    property real volume: 1

    // Marked, for AppSounds.qml not to show them as an application.
    function command(sound) {
        return ["pw-play", "--media-role", "Notification", "-P", "{ x-shell-sound = true }", `${folder}/${sound}.oga`];
    }
    // Only the last one.
    function play(sound) {
        player.running = false;
        player.command = command(sound);
        player.running = true;
    }
    function hear() {
        play(tones.includes(Settings.notificationTone) ? Settings.notificationTone : tones[0]);
    }
    function setVolume(volume) {
        root.volume = volume;
        moved.restart();
    }
    // Other programs can change it too.
    function readVolume() {
        reader.running = true;
    }
    Component.onCompleted: readVolume()
    Process {
        id: reader
        command: ["pw-metadata", "-n", "route-settings", "0", root.volumeKey]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = text.match(/value:'(\{.*\})'/)?.[1];
                if (!value || moved.running || writer.running) {
                    return;
                }
                try {
                    const { volumes, mute } = JSON.parse(value);
                    root.volume = mute ? 0 : Math.min(1, Math.cbrt(Math.max(...volumes ?? [1])));
                } catch (error) {
                    console.warn(`Volume of the notifications: ${error}`);
                }
            }
        }
    }
    Process {
        id: writer
        command: ["pw-metadata", "-n", "route-settings", "0", root.volumeKey,
            JSON.stringify({ volumes: [Math.pow(root.volume, 3)], channels: ["MONO"], mute: false }), "Spa:String:JSON"]
        onExited: root.hear()
    }
    // Once it stops moving.
    Timer { id: moved; interval: 350; onTriggered: writer.running = true }
    Process { id: player }

    function notify(notification) {
        const hints = notification.hints;
        const isQuiet = Notifications.listOpen || Notifications.doNotDisturb && notification.urgency !== NotificationUrgency.Critical;
        // Those with a sound of their own say so. The alarms already ring.
        const isOwn = hints["suppress-sound"] || "sound-file" in hints || "x-shell-alarm" in hints;
        if (!Settings.notificationSound || isQuiet || isOwn || notification.urgency === NotificationUrgency.Low || Date.now() - lastTime < 2000) {
            return;
        }
        lastTime = Date.now();
        hear();
    }

    // While an alarm rings, the music waits and a muted computer is heard. Then everything goes back.
    property var paused: []
    property var unmuted: null
    function makeRoom() {
        paused = [...paused, ...Music.playing.filter(p => p.canPause)];
        paused.forEach(player => player.pause());
        const sink = Pipewire.defaultAudioSink;
        if (sink?.audio?.muted && volume > 0) {
            sink.audio.muted = false;
            unmuted = sink;
        }
    }
    function giveRoomBack() {
        if (unmuted?.audio) {
            unmuted.audio.muted = true;
        }
        unmuted = null;
        paused.filter(p => p && Music.players.includes(p) && !p.isPlaying).forEach(player => player.play());
        paused = [];
    }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
}
