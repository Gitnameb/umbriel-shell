pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// What is playing, in any program that lets others control it: music players, browsers, videos.
Singleton {
    id: root
    // Those with something to play.
    readonly property var players: Mpris.players.values.filter(p => p.trackTitle !== "")
    readonly property var playing: players.filter(p => p.isPlaying)
    // The one shown and controlled: the last one that started or was chosen.
    property var current: null
    onPlayersChanged: pick()
    onPlayingChanged: pick()
    Component.onCompleted: pick()
    function pick() {
        if (playing.length > 0 ? !playing.includes(current) : !players.includes(current)) {
            current = playing[0] ?? players[0] ?? null;
        }
    }

    // Each program names itself in its own way; its menu entry has the name people know.
    function appName(player) {
        return DesktopEntries.heuristicLookup(player?.desktopEntry || player?.identity || "")?.name ?? player?.identity ?? "";
    }
    function artist(player) {
        return player?.trackArtist || appName(player);
    }

    function toggle() {
        if (current?.canTogglePlaying) {
            current.togglePlaying();
        }
    }
    function next() {
        if (current?.canGoNext) {
            current.next();
        }
    }
    function previous() {
        if (current?.canGoPrevious) {
            current.previous();
        }
    }
}
