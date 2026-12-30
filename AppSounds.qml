pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire

// Which applications are playing something, and the volume of each one. WirePlumber remembers it.
Singleton {
    id: root
    // Everything that applications play. What passes on the sound of others, such as Easy Effects, is told by its properties.
    readonly property var streams: Pipewire.nodes.values.filter(n => (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream && n.audio)
    // Its properties are only known while tracked.
    PwObjectTracker { objects: root.streams }
    // [{ id, name, icon, nodes, programs }], with programs being the numbers of its processes.
    readonly property var playing: {
        const apps = [];
        for (const node of streams) {
            // Neither those of the shell itself, of AlertSounds.qml.
            if (!node.ready || Sound.isPassedOn(node) || "x-shell-sound" in node.properties) {
                continue;
            }
            const app = Sound.appOf(node.properties);
            let known = apps.find(a => a.id === app.id);
            if (!known) {
                known = Object.assign({ nodes: [], programs: [] }, app);
                apps.push(known);
            }
            known.nodes.push(node);
            known.programs.push(Number(node.properties["application.process.id"]));
        }
        return apps;
    }
    // The volume of an application changed from the bar.
    signal stepped(string id)

    function find(id) {
        return playing.find(app => app.id === id) ?? null;
    }
    // The one of a window, or null if it plays nothing or cannot be told.
    function ofWindow(info) {
        const id = Apps.ofWindow(info.app_id)?.id ?? (info.app_id ?? "").toLowerCase().replace(/\.exe$/, "");
        return playing.find(app => info.pid > 0 && app.programs.includes(info.pid)) ?? find(id);
    }
    // The sounds of the same application move together; the louder one is told.
    function volume(app) {
        return Math.min(1, Math.max(0, ...(app?.nodes ?? []).map(n => n.audio?.volume ?? 0)));
    }
    function isMuted(app) {
        return app !== null && app.nodes.every(n => n.audio?.muted ?? false);
    }
    function setVolume(app, value) {
        app.nodes.forEach(n => n.audio.volume = value);
    }
    function toggleMuted(app) {
        const muted = !isMuted(app);
        app.nodes.forEach(n => n.audio.muted = muted);
    }
    function step(app, steps) {
        setVolume(app, Sound.stepped(volume(app), steps));
        stepped(app.id);
    }
}
