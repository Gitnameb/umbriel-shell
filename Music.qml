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

    // A live broadcast: as it has no end, browsers give the largest number there is, thousands of years.
    readonly property bool isLive: isBroadcast(current)
    function isBroadcast(player) {
        return (player?.lengthSupported ?? false) && player.length > 1e9;
    }
    // How long it has been playing is counted here: some, such as YouTube, start again every few seconds.
    readonly property string liveTrack: isLive ? `${current.dbusName} ${current.metadata["mpris:trackid"] ?? current.trackTitle}` : ""
    readonly property bool isLivePlaying: isLive && current.isPlaying
    property real livePlayed: 0
    property real liveSince: 0
    onLiveTrackChanged: {
        // It may have started before the shell. Some may count from a date instead, which says nothing here.
        const position = isLive ? current.position : 0;
        livePlayed = position < 1e6 ? position : 0;
        liveSince = isLivePlaying ? Date.now() : 0;
    }
    onIsLivePlayingChanged: {
        if (isLivePlaying && liveSince === 0) {
            liveSince = Date.now();
        } else if (!isLivePlaying && liveSince > 0) {
            livePlayed = liveSeconds();
            liveSince = 0;
        }
    }
    function liveSeconds() {
        return livePlayed + (liveSince > 0 ? (Date.now() - liveSince) / 1000 : 0);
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
