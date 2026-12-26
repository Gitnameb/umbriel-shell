pragma Singleton
import QtQuick
import Quickshell

// The screens: where each one is, its scale, resolution, refresh rate and rotation. A change that could leave nothing to
// see is a trial until it is confirmed: without an answer it goes back by itself.
Singleton {
    id: root
    readonly property int trialSeconds: 15
    // As Umbriel describes them.
    property var known: []
    // The ones in use, and the ones turned off.
    readonly property var all: known.filter(s => s.enabled)
    readonly property var off: known.filter(s => !s.enabled)
    readonly property int realCount: all.filter(s => !isVirtual(s)).length
    property string chosenName: ""
    readonly property var current: all.find(s => s.name === chosenName) ?? all.find(s => s.focused) ?? all[0] ?? null
    readonly property var modes: current?.modes ?? []
    readonly property var mode: modes.find(m => m.current) ?? null
    readonly property var keys: [].concat(...known.map(s => ["scale", "mode", "transform", "enabled", "position"].map(option => key(s, option))))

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

    // Without those where the launcher does not fit, as with the sizes.
    readonly property var rotations: ["normal", "90", "180", "270"]
        .filter(r => r === current?.transform || r === "normal" || mode && fits(mode, 1, isSideways(r)))

    // The change that waits for an answer: { key, value }.
    property var trial: null
    property int secondsLeft: 0

    function key(screen, option) {
        return `output."${screen.name}".${option}`;
    }
    function sameSize(a, b) {
        return a.width === b.width && a.height === b.height;
    }
    function isVirtual(screen) {
        return screen.name === VirtualScreen.output;
    }
    function nameOf(screen) {
        return isVirtual(screen) ? Translations.t.virtualScreen : screen.model || screen.name;
    }
    // "90", "270", "flipped-90" and "flipped-270".
    function isSideways(transform) {
        return /90|270/.test(transform ?? "");
    }
    function rotationText(transform) {
        return transform === "normal" ? Translations.t.noRotation : `${transform}°`;
    }
    function fits(m, scale, sideways) {
        const [width, height] = sideways ?? isSideways(current?.transform) ? [m.height, m.width] : [m.width, m.height];
        return width / scale >= Theme.launcherWidth + 16 && height / scale >= Theme.launcherHeight + Theme.barHeight + 16;
    }
    function sizeText(m, scale) {
        return `${Math.round(m.width / (scale ?? 1))} × ${Math.round(m.height / (scale ?? 1))}`;
    }
    // What fits in the screen in use with that scale.
    function roomText(scale) {
        return sizeText(isSideways(current?.transform) ? { width: mode.height, height: mode.width } : mode, scale);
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

    function setRotation(transform) {
        if (transform !== current.transform) {
            tryOut(key(current, "transform"), transform);
        }
    }
    function turnOff(screen) {
        tryOut(key(screen, "enabled"), false);
    }
    function turnOn(screen) {
        if (UmbrielSettings.chosen[key(screen, "enabled")] === false) {
            UmbrielSettings.reset([key(screen, "enabled")]);
        } else {
            UmbrielSettings.set(key(screen, "enabled"), true);
        }
    }

    // Places are rectangles, { x, y, width, height }, in the coordinates that the windows use.
    function rectOf(screen) {
        return Object.assign({ name: screen.name }, screen.position, screen.logical_size);
    }
    function boundsOf(rects) {
        const x = Math.min(...rects.map(r => r.x));
        const y = Math.min(...rects.map(r => r.y));
        return {
            x, y,
            width: Math.max(1, ...rects.map(r => r.x + r.width - x)),
            height: Math.max(1, ...rects.map(r => r.y + r.height - y))
        };
    }
    // How much of a side they have in front of each other; negative when they are apart.
    function sharedWidth(a, b) {
        return Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x);
    }
    function sharedHeight(a, b) {
        return Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y);
    }
    function overlap(a, b) {
        return sharedWidth(a, b) > 0 && sharedHeight(a, b) > 0;
    }
    function touch(a, b) {
        return sharedWidth(a, b) === 0 && sharedHeight(a, b) > 0 || sharedHeight(a, b) === 0 && sharedWidth(a, b) > 0;
    }
    // The nearest place next to one of the others: the pointer only goes through sides that touch.
    function snap(rect, others) {
        if (others.length === 0 || others.some(o => touch(rect, o)) && !others.some(o => overlap(rect, o))) {
            return rect;
        }
        // Along a side: in line with the other one when it is almost there, and always with a good part in front of it.
        const along = (at, size, otherAt, otherSize) => {
            const near = [otherAt, otherAt + otherSize - size, otherAt + Math.round((otherSize - size) / 2)]
                .sort((a, b) => Math.abs(a - at) - Math.abs(b - at))[0];
            const least = Math.round(Math.min(size, otherSize) / 4);
            return Math.abs(near - at) < otherSize / 8 ? near
                : Math.round(Math.max(otherAt - size + least, Math.min(otherAt + otherSize - least, at)));
        };
        const places = [].concat(...others.map(o => {
            const x = along(rect.x, rect.width, o.x, o.width);
            const y = along(rect.y, rect.height, o.y, o.height);
            return [{ x: o.x - rect.width, y }, { x: o.x + o.width, y }, { x, y: o.y - rect.height }, { x, y: o.y + o.height }];
        })).map(place => Object.assign({}, rect, place)).filter(place => !others.some(o => overlap(place, o)));
        const distance = place => Math.hypot(place.x - rect.x, place.y - rect.y);
        return places.sort((a, b) => distance(a) - distance(b))[0] ?? rect;
    }
    // All of them next to each other, starting at 0,0.
    function arrange(rects) {
        const placed = [];
        const left = [...rects];
        while (left.length > 0) {
            // First the ones that are already right, not to move them because of the others.
            const next = Math.max(0, left.findIndex(rect => snap(rect, placed) === rect));
            placed.push(snap(left.splice(next, 1)[0], placed));
        }
        const { x, y } = boundsOf(placed);
        return placed.map(rect => Object.assign({}, rect, { x: rect.x - x, y: rect.y - y }));
    }
    function savePlaces(rects) {
        const places = {};
        rects.forEach(rect => places[key(rect, "position")] = [rect.x, rect.y]);
        UmbrielSettings.setAll(places);
    }
    function realRects() {
        return all.filter(s => !isVirtual(s)).map(s => rectOf(s)).sort((a, b) => a.x - b.x || a.y - b.y);
    }
    function move(screen, x, y) {
        const rect = Object.assign(rectOf(screen), { x, y });
        if (isVirtual(screen)) {
            // Only at one of the ends.
            const others = boundsOf(realRects());
            Settings.virtualScreenOnLeft = x + rect.width / 2 < others.x + others.width / 2;
        } else {
            savePlaces(arrange([...realRects().filter(r => r.name !== screen.name), rect]));
        }
        readAgain.restart();
    }
    // To the other side of the ones that are there: -1, 0 or 1 in each direction.
    function moveBeyond(screen, stepX, stepY) {
        const others = boundsOf(all.filter(s => s !== screen).map(s => rectOf(s)));
        const rect = rectOf(screen);
        move(screen,
            stepX < 0 ? others.x - rect.width : stepX > 0 ? others.x + others.width : others.x,
            stepY < 0 ? others.y - rect.height : stepY > 0 ? others.y + others.height : others.y);
    }
    // A screen that changes its size, or goes away, leaves a hole or covers another one.
    function settle() {
        const now = realRects();
        if (trial || now.length < 2 || !now.some(rect => key(rect, "position") in UmbrielSettings.chosen)) {
            return;
        }
        const wanted = arrange(now);
        if (wanted.some(rect => String(UmbrielSettings.chosen[key(rect, "position")]) !== String([rect.x, rect.y]))) {
            savePlaces(wanted);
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
        Umbriel.request({ cmd: "outputs" }, answer => {
            known = answer.ok ?? [];
            settle();
        });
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
