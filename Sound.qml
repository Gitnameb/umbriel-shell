pragma Singleton
import Quickshell

// The sound, the same in the bar and in the sliders. audio: that of a PipeWire node.
Singleton {
    // How much each turn of the wheel or key moves the volume.
    readonly property real stepSize: 0.02

    function stepped(volume, steps) {
        // Rounded, not to gather decimals.
        return Math.max(0, Math.min(1, Math.round((volume + steps * stepSize) * 100) / 100));
    }
    function step(audio, steps) {
        audio.volume = stepped(audio.volume, steps);
    }
    function volumeGlyph(audio) {
        const volume = audio?.volume ?? 0;
        return audio?.muted ? "volume-off" : volume < 0.005 ? "volume-0" : volume < 0.5 ? "volume-1" : "volume-2";
    }
    function microphoneGlyph(audio) {
        return audio?.muted ? "microphone-off" : "microphone";
    }

    // What plays the sound of others: Easy Effects, or a virtual output.
    function isPassedOn(node) {
        const properties = node.properties;
        return node.name.startsWith("ee_") || /easyeffects/i.test(node.name + properties["application.id"]) || properties["node.link-group"] !== undefined;
    }
    // Who plays something, by the properties of its node: { id, name, icon }.
    function appOf(properties) {
        // Those that use ALSA say "ALSA plug-in [name]", and the ones of Windows give their file.
        const name = (properties["application.name"] ?? "").replace(/^ALSA plug-in \[(.*)\]$/, "$1").replace(/\.exe$/i, "");
        const program = (properties["application.process.binary"] ?? "").replace(/^.*\//, "").replace(/\.exe$/i, "");
        // The program goes before the name, which is "Chromium" in many that are made with it. These run others, and tell nothing.
        const isRunner = /^(wine|python|java|electron|node|perl|sh$|bash$)/i.test(program);
        const isBorrowed = name === "Chromium" && !/^chrom/i.test(program);
        const names = [properties["pipewire.access.portal.app_id"], properties["application.id"], isRunner ? "" : program, isBorrowed ? "" : name];
        const entry = names.filter(n => n).map(n => Apps.ofWindow(n)).find(found => found)
            // Such as "brave", of brave-browser.
            ?? (program && !isRunner ? DesktopEntries.applications.values.find(app => app.id.toLowerCase().startsWith(`${program.toLowerCase()}-`)) : null);
        const title = entry?.name || (isBorrowed ? program : name) || program || properties["media.name"] || properties["node.name"] || "";
        const icon = Quickshell.iconPath(entry?.icon ?? "", true) || Quickshell.iconPath(properties["application.icon-name"] ?? "", true);
        return { id: entry?.id ?? title.toLowerCase(), name: title, icon: icon || Quickshell.iconPath("application-x-executable") };
    }
}
