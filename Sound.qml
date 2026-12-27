pragma Singleton
import Quickshell

// The sound, the same in the bar and in the sliders. audio: that of a PipeWire node.
Singleton {
    // How much each turn of the wheel or key moves the volume.
    readonly property real stepSize: 0.02

    function step(audio, steps) {
        // Rounded, not to gather decimals.
        audio.volume = Math.max(0, Math.min(1, Math.round((audio.volume + steps * stepSize) * 100) / 100));
    }
    function volumeGlyph(audio) {
        const volume = audio?.volume ?? 0;
        return audio?.muted ? "volume-off" : volume < 0.005 ? "volume-0" : volume < 0.5 ? "volume-1" : "volume-2";
    }
    function microphoneGlyph(audio) {
        return audio?.muted ? "microphone-off" : "microphone";
    }
}
