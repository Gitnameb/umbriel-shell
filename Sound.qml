pragma Singleton
import Quickshell

// The icons of the sound, the same in the bar and in the sliders. audio: that of a PipeWire node.
Singleton {
    function volumeGlyph(audio) {
        const volume = audio?.volume ?? 0;
        return audio?.muted ? "volume-off" : volume < 0.005 ? "volume-0" : volume < 0.5 ? "volume-1" : "volume-2";
    }
    function microphoneGlyph(audio) {
        return audio?.muted ? "microphone-off" : "microphone";
    }
}
