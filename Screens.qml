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
    // Those that it announces, and those typed by hand, with how they were saved in "own".
    readonly property var modes: {
        const own = (Settings.ownModes[current?.name] ?? []).map(text => Object.assign(parseMode(text), { own: text, current: false, preferred: false }));
        const isSame = (a, b) => sameSize(a, b) && Math.abs(a.refresh_mhz - b.refresh_mhz) < 600;
        // The one in use is there too, with the rate that it really got.
        const announced = (current?.modes ?? []).map(m => Object.assign({}, m, { own: own.find(o => isSame(o, m))?.own }));
        return [...announced, ...own.filter(o => !announced.some(m => m.own === o.own))];
    }
    readonly property var mode: modes.find(m => m.current) ?? null
    readonly property var keys: [].concat(...known.map(s => ["scale", "mode", "transform", "enabled", "position", "inset"].map(option => key(s, option))))

    // One of each size, the largest first. Without those where the launcher does not fit, as there would be no way back
    // from here.
    readonly property var resolutions: modes.filter((m, i) => modes.findIndex(o => sameSize(o, m)) === i && (m.current || fits(m, scaleFor(m))))
        .sort((a, b) => b.width * b.height - a.width * a.height)
    // Those of the resolution in use, the fastest first.
    readonly property var rates: {
        const own = modes.filter(m => mode && sameSize(m, mode)).sort((a, b) => b.refresh_mhz - a.refresh_mhz);
        return own.filter((m, i) => own.findIndex(o => rateText(o) === rateText(m)) === i);
    }
    // Only those that leave room for the launcher, and always the one in use.
    readonly property var scales: {
        const found = [0.8, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2, 2.5, 3].filter(s => mode && fits(mode, s));
        const own = current && !isAutomatic ? current.scale : found[0] ?? 1;
        return (found.some(s => Math.abs(s - own) < 0.01) ? found : [...found, own]).sort((a, b) => a - b);
    }

    // Without a scale of its own, everything takes the same part of the screen as in one of 1920 × 1080, whatever the resolution.
    readonly property bool canBeAutomatic: current !== null && key(current, "scale") in (UmbrielSettings.automatic ?? {})
    readonly property bool isAutomatic: canBeAutomatic && !(key(current, "scale") in UmbrielSettings.chosen) && trial?.key !== key(current, "scale")

    // Without those where the launcher does not fit, as with the sizes.
    readonly property var rotations: ["normal", "90", "180", "270"]
        .filter(r => r === current?.transform || r === "normal" || mode && fits(mode, scaleFor(mode), isSideways(r)))

    // The change that waits for an answer: { key, value, mode }, with the mode only when that is what changes.
    property var trial: null
    property int secondsLeft: 0
    // The resolution that the screen did not take, to tell it.
    property string refused: ""
    onTrialChanged: saved.trial = JSON.stringify(trial)
    // A reload of the shell must not leave a screen as it was being tried: it asks again.
    function resume() {
        if (trial === null && saved.trial !== "null") {
            secondsLeft = trialSeconds;
            trial = JSON.parse(saved.trial);
        }
    }
    PersistentProperties {
        id: saved
        reloadableId: "screens"
        property string trial: "null"
        onLoaded: root.resume()
        onReloaded: root.resume()
    }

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
    // The shape of a size as screens are sold, such as "16:9" or "19.5:9". Few of them are exact: 1366x768 is 16:9 too.
    function ratioText(m) {
        const shape = Math.max(m.width, m.height) / Math.min(m.width, m.height);
        const known = [["1:1", 1], ["5:4", 5 / 4], ["4:3", 4 / 3], ["3:2", 3 / 2], ["16:10", 16 / 10], ["5:3", 5 / 3], ["16:9", 16 / 9], ["17:9", 17 / 9], ["18:9", 2],
            ["18.5:9", 18.5 / 9], ["19:9", 19 / 9], ["19.5:9", 19.5 / 9], ["20:9", 20 / 9], ["21:9", 64 / 27], ["32:9", 32 / 9]];
        const off = pair => Math.abs(shape / pair[1] - 1);
        const nearest = known.reduce((best, pair) => off(pair) < off(best) ? pair : best);
        const name = off(nearest) < 0.012 ? nearest[0] : `${Number(shape.toFixed(2))}:1`;
        return m.width >= m.height ? name : name.split(":").reverse().join(":");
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
        } else if (isAutomatic) {
            // The same for now, but it stays when the resolution changes.
            UmbrielSettings.set(key(current, "scale"), scale);
        }
    }
    function automaticScale(m) {
        const scale = Math.min(Math.max(m.width, m.height) / 1920, Math.min(m.width, m.height) / 1080);
        // Smaller letters could not be read. Programs draw in steps of 1/120.
        return Math.round(Math.max(0.5, Math.min(3, scale)) * 120) / 120;
    }
    // The one that a mode of the screen in use would have.
    function scaleFor(m) {
        return isAutomatic ? automaticScale(m) : current.scale;
    }
    function setAutomatic() {
        revert();
        UmbrielSettings.reset([key(current, "scale")]);
    }
    function updateAutomatic() {
        const found = {};
        for (const screen of all) {
            const own = key(screen, "scale");
            const m = trial?.mode && trial.key === key(screen, "mode") ? trial.mode : screen.modes.find(m => m.current);
            // The size of the virtual one is chosen for what shows it.
            if (!m || isVirtual(screen)) {
                continue;
            }
            const scale = automaticScale(m);
            // One written by hand in the configuration of Umbriel is respected.
            if (Math.abs(screen.scale - 1) < 0.01 || Math.abs(screen.scale - scale) < 0.01 || own in UmbrielSettings.chosen || UmbrielSettings.isSent(own)) {
                found[own] = scale;
            }
        }
        if (JSON.stringify(found) !== JSON.stringify(UmbrielSettings.automatic)) {
            UmbrielSettings.automatic = found;
        }
    }
    function setMode(m) {
        if (m !== mode) {
            tryOut(key(current, "mode"), `${m.width}x${m.height}@${m.refresh_mhz / 1000}`, m);
        }
    }
    // From what someone types, such as "1920 × 864" or "1920x864@75"; null when it is not one, or there would be no way back from it.
    function parseMode(text) {
        const [, width, height, rate] = text.match(/^\s*(\d+)\s*[x×*]\s*(\d+)\s*(?:@\s*(\d+(?:[.,]\d+)?)\s*(?:hz)?)?\s*$/i) ?? [];
        const m = { width: Number(width), height: Number(height), refresh_mhz: Math.round(Number((rate ?? "60").replace(",", ".")) * 1000) };
        return m.width > 0 && m.height > 0 && m.refresh_mhz >= 23000 && m.refresh_mhz <= 500000 ? m : null;
    }
    function canAdd(text) {
        const m = parseMode(text);
        // A much larger one than those of the screen is a mistake, and could take all the memory of the graphics card.
        const most = side => 2 * Math.max(...current.modes.map(o => o[side]));
        return m !== null && m.width <= most("width") && m.height <= most("height") && fits(m, scaleFor(m));
    }
    // It is only saved once someone tells that it is seen.
    function addMode(text) {
        const m = parseMode(text);
        const known = modes.find(o => sameSize(o, m) && Math.abs(o.refresh_mhz - m.refresh_mhz) < 600);
        if (known) {
            setMode(known);
        } else {
            m.own = `${m.width}x${m.height}@${m.refresh_mhz / 1000}`;
            setMode(m);
        }
    }
    function removeMode(m) {
        const own = Object.assign({}, Settings.ownModes);
        own[current.name] = own[current.name].filter(text => text !== m.own);
        // To the recommended one, which can always be seen.
        if (m.current) {
            UmbrielSettings.reset([key(current, "mode")]);
        }
        Settings.ownModes = own;
    }
    // The fastest one of that size.
    function setResolution(size) {
        if (!sameSize(size, mode)) {
            setMode(modes.filter(m => sameSize(m, size)).sort((a, b) => b.refresh_mhz - a.refresh_mhz)[0]);
        }
    }

    // Pixels left black at the top, right, bottom and left, where the screen is damaged or covered.
    readonly property string edgesKey: current ? key(current, "inset") : ""
    readonly property var edges: UmbrielSettings.chosen[edgesKey] ?? current?.inset ?? [0, 0, 0, 0]
    // Older versions of Umbriel do not have it.
    readonly property bool hasEdges: current?.inset !== undefined
    // The launcher has to fit in what is left.
    function mostEdge(index) {
        const side = index % 2 === 0;
        const m = isSideways(current.transform) ? { width: mode.height, height: mode.width } : mode;
        const room = side ? m.height - (Theme.launcherHeight + Theme.barHeight + 16) * current.scale : m.width - (Theme.launcherWidth + 16) * current.scale;
        return Math.max(4, Math.floor(Math.min(room - edges[(index + 2) % 4], (side ? m.height : m.width) * 0.45) / 4) * 4);
    }
    function setEdges(edges) {
        if (edges.some(pixels => pixels > 0)) {
            UmbrielSettings.set(edgesKey, edges);
        } else {
            UmbrielSettings.reset([edgesKey]);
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

    function tryOut(key, value, mode) {
        revert();
        trial = { key, value, mode, screen: current.name };
        refused = "";
        secondsLeft = trialSeconds;
        Umbriel.setConfig(key, value);
        // At once, not to see the new size with the scale of the other.
        updateAutomatic();
        readAgain.restart();
        if (mode) {
            refusal.restart();
        }
    }
    function keep() {
        const { key, value, mode, screen } = trial;
        trial = null;
        const saved = Settings.ownModes[screen] ?? [];
        if (mode?.own && !saved.includes(mode.own)) {
            Settings.ownModes = Object.assign({}, Settings.ownModes, { [screen]: [...saved, mode.own] });
        }
        UmbrielSettings.set(key, value);
    }
    function revert() {
        if (!trial) {
            return;
        }
        const { key } = trial;
        trial = null;
        if (key in UmbrielSettings.all) {
            Umbriel.setConfig(key, UmbrielSettings.all[key]);
        } else {
            Umbriel.unsetConfig(key);
        }
        readAgain.restart();
    }
    function read() {
        Umbriel.request({ cmd: "outputs" }, answer => {
            known = answer.ok ?? [];
            updateAutomatic();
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
    // Umbriel goes to the recommended one when the screen, or the graphics card, does not take the one that is asked for.
    Timer {
        id: refusal
        interval: 2000
        onTriggered: {
            const tried = root.trial?.mode;
            const now = root.known.find(s => s.name === root.trial?.screen)?.modes.find(m => m.current);
            if (tried && now && !root.sameSize(tried, now)) {
                root.refused = root.sizeText(tried);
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
    // Something else can change the resolution, such as wlr-randr.
    readonly property string sizes: Quickshell.screens.map(s => `${s.name} ${s.width}x${s.height}`).join()
    onSizesChanged: readAgain.restart()
    Connections {
        target: UmbrielSettings
        function onApplied() { readAgain.restart(); }
    }
    readonly property bool isReady: Umbriel.isReady
    onIsReadyChanged: start()
    Component.onCompleted: start()
    function start() {
        if (isReady) {
            read();
        }
    }
}
