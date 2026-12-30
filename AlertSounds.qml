pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire

// What the shell itself plays: the notifications, if they are wanted, and the alarms. Both have the same volume, which is a part of the one of
// the computer: louder than it could hurt with headphones.
Singleton {
    id: root
    readonly property string folder: "/usr/share/sounds/freedesktop/stereo"
    // Of the notifications. Their names are in Translations.qml.
    readonly property var tones: ["message-new-instant", "message", "bell", "complete"]
    property real lastTime: 0

    // Marked, for AppSounds.qml not to show them as an application, nor WirePlumber to give them the volume of the last time.
    function command(sound, role) {
        // As the sliders of the volume, which go by what is heard.
        return ["pw-play", "--volume", `${Math.pow(Settings.alertVolume, 3)}`, "--media-role", role, "-P", "{ x-shell-sound = true state.restore-props = false }", `${folder}/${sound}.oga`];
    }
    // Only the last one.
    function play(sound, role) {
        player.running = false;
        player.command = command(sound, role);
        player.running = true;
    }
    function hear() {
        play(tones.includes(Settings.notificationTone) ? Settings.notificationTone : tones[0], "Notification");
    }
    function setVolume(volume) {
        Settings.alertVolume = volume;
        moved.restart();
    }
    // Once it stops moving.
    Timer { id: moved; interval: 350; onTriggered: root.hear() }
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
        if (sink?.audio?.muted && Settings.alertVolume > 0) {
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
