import QtQuick
import Quickshell

// Sends a notification when the processor or the graphics card stays too hot: once, until it cools down.
Scope {
    component Watch: Scope {
        id: watch
        required property var part
        required property string title
        readonly property real heat: part.available ? part.heat : 0

        // Not again when the shell reloads.
        PersistentProperties {
            id: saved
            reloadableId: `heat-${watch.title}`
            property bool announced: false
        }
        onHeatChanged: {
            // A margin, so that a temperature going back and forth does not repeat it.
            if (heat < Theme.warmHeat) {
                saved.announced = false;
            }
        }
        // Peaks of a few seconds are normal. Longer than the slowest reading, so that at least two agree.
        Timer {
            running: watch.heat >= Theme.hotHeat && !saved.announced
            interval: 12000
            onTriggered: {
                saved.announced = true;
                Quickshell.execDetached(["notify-send", "-a", watch.title, "-i", "temperature-warm", "-u", "critical",
                    Translations.t.tooHot.arg(Math.round(watch.part.temperature)),
                    Translations.t.heatLimit.arg(Math.round(watch.part.limit))]);
            }
        }
    }
    Watch { part: Hardware.processor; title: Translations.t.processor }
    Watch { part: Hardware.graphics; title: Translations.t.graphics }
}
