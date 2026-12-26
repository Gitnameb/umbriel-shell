pragma Singleton
import QtQuick
import Quickshell

// The screens and their scale, resolution and refresh rate. A change is a trial until it is confirmed: without an answer
// it goes back by itself, in case nothing can be seen.
Singleton {
    id: root
    readonly property int trialSeconds: 15
    // As Umbriel describes them; the ones in use.
    property var all: []
    property string chosenName: ""
    readonly property var current: all.find(s => s.name === chosenName) ?? all.find(s => s.focused) ?? all[0] ?? null
    readonly property var modes: current?.modes ?? []
    readonly property var mode: modes.find(m => m.current) ?? null
    readonly property var keys: [].concat(...all.map(s => [key(s, "scale"), key(s, "mode")]))

    // One of each size, the largest first. Without those where the launcher does not fit, as there would be no way back
    // from here.
    readonly property var resolutions: modes.filter((m, i) => modes.findIndex(o => sameSize(o, m)) === i && (m.current || fits(m, 1)))
        .sort((a, b) => b.width * b.height - a.width * a.height)
    // Those of the resolution in use, the fastest first.
    readonly property var rates: {
        const own = modes.filter(m => mode && sameSize(m, mode)).sort((a, b) => b.refresh_mhz - a.refresh_mhz);
        return own.filter((m, i) => own.findIndex(o => rateText(o) === rateText(m)) === i);
    }
    // Only those that leave room for the launcher, and always the one in use.
    readonly property var scales: {
        const found = [1, 1.1, 1.25, 1.5, 1.75, 2, 2.5, 3].filter(s => s === 1 || mode && fits(mode, s));
        const own = current?.scale ?? 1;
        return (found.some(s => Math.abs(s - own) < 0.01) ? found : [...found, own]).sort((a, b) => a - b);
    }

    // The change that waits for an answer: { key, value }.
    property var trial: null
    property int secondsLeft: 0

    function key(screen, option) {
        return `output."${screen.name}".${option}`;
    }
    function sameSize(a, b) {
        return a.width === b.width && a.height === b.height;
    }
    function fits(m, scale) {
        return m.width / scale >= Theme.launcherWidth + 16 && m.height / scale >= Theme.launcherHeight + Theme.barHeight + 16;
    }
    function sizeText(m, scale) {
        return `${Math.round(m.width / (scale ?? 1))} × ${Math.round(m.height / (scale ?? 1))}`;
    }
    function rateText(m) {
        return `${Number((m.refresh_mhz / 1000).toFixed(2))} Hz`;
    }
    function setScale(scale) {
        if (Math.abs(scale - current.scale) > 0.001) {
            tryOut(key(current, "scale"), scale);
        }
    }
    function setMode(m) {
        if (m !== mode) {
            tryOut(key(current, "mode"), `${m.width}x${m.height}@${m.refresh_mhz / 1000}`);
        }
    }
    // The fastest one of that size.
    function setResolution(size) {
        if (!sameSize(size, mode)) {
            setMode(modes.filter(m => sameSize(m, size)).sort((a, b) => b.refresh_mhz - a.refresh_mhz)[0]);
        }
    }

    function tryOut(key, value) {
        revert();
        trial = { key, value };
        secondsLeft = trialSeconds;
        Umbriel.setConfig(key, value);
        readAgain.restart();
    }
    function keep() {
        const { key, value } = trial;
        trial = null;
        UmbrielSettings.set(key, value);
    }
    function revert() {
        if (!trial) {
            return;
        }
        const { key } = trial;
        trial = null;
        if (key in UmbrielSettings.chosen) {
            Umbriel.setConfig(key, UmbrielSettings.chosen[key]);
        } else {
            Umbriel.unsetConfig(key);
        }
        readAgain.restart();
    }
    function read() {
        Umbriel.request({ cmd: "outputs" }, answer => all = (answer.ok ?? []).filter(s => s.enabled));
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.trial !== null
        onTriggered: {
            root.secondsLeft--;
            if (root.secondsLeft <= 0) {
                root.revert();
            }
        }
    }
    // A screen takes a moment to change.
    Timer { id: readAgain; interval: 400; onTriggered: root.read() }
    Connections {
        target: Quickshell
        function onScreensChanged() { readAgain.restart(); }
    }
    Connections {
        target: UmbrielSettings
        function onChosenChanged() { readAgain.restart(); }
    }
}
