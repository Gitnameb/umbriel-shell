pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Corrections with any keyboard, and the suggestions of the on-screen one. writing.py does it, and only runs while it is of use.
Singleton {
    id: root
    // What the word at the cursor could be, and which one of them the space would write, or -1.
    property var words: []
    property int main: -1
    // "", "downloading", "ready", "offline" or "taken", as writing.py tells it.
    property string status: ""

    // The words of each layout, by its name in XKB.
    readonly property var dictionaries: ({
        es: "es", latam: "es", us: "en_US", gb: "en_GB", au: "en_GB", ca: "fr", ch: "de", de: "de", at: "de", fr: "fr", be: "fr", it: "it", pt: "pt_PT", br: "pt_BR",
        ru: "ru", pl: "pl", cz: "cs", dk: "da", no: "nb", se: "sv", fi: "fi", nl: "nl", gr: "el", hr: "hr", il: "iw", lt: "lt", lv: "lv", ro: "ro",
        si: "sl", rs: "sr", tr: "tr"
    })
    function dictionaryOf(layout) {
        return dictionaries[layout.replace(/\(.*/, "")] ?? "";
    }
    // The one in use first, or the next with words when it has none, as the Japanese one, which writes Latin letters. The words of the others
    // are not mistakes, nor those in English, which are everywhere.
    readonly property var languages: {
        const own = [ScreenKeyboard.layout, ...Keyboard.chosen].map(id => dictionaryOf(id)).filter(name => name !== "");
        return own.length === 0 ? [] : [...own, "en_US"].filter((name, i, all) => all.indexOf(name) === i);
    }
    // In code, everything would be a mistake.
    readonly property bool isPaused: {
        const categories = Apps.ofWindow(Umbriel.windows.find(w => w.active)?.app_id)?.categories ?? [];
        return ScreenKeyboard.covers > 0 || categories.some(name => ["TerminalEmulator", "Development", "IDE", "Game"].includes(name));
    }
    readonly property bool suggests: Settings.suggestsWords && ScreenKeyboard.isOpen && !ScreenKeyboard.isOwn
    readonly property var options: ({ corrects: Settings.correctsWriting, suggests, paused: isPaused })
    readonly property bool isNeeded: Settings.isLoaded && !ScreenKeyboard.isOwn && languages.length > 0 && (Settings.correctsWriting || suggests)
    onIsNeededChanged: {
        tries = 0;
        agent.running = isNeeded;
    }
    // When the shell starts again, the one of before may still be there for a moment.
    property int tries: 0
    Timer {
        id: retry
        interval: 1500
        onTriggered: agent.running = root.isNeeded
    }
    onLanguagesChanged: send({ languages })
    onOptionsChanged: send(options)

    function send(order) {
        if (agent.running) {
            agent.write(`${JSON.stringify(order)}\n`);
        }
    }
    function choose(word) {
        send({ choose: word });
    }
    Process {
        id: agent
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("writing.py")]
        onStarted: {
            root.send(root.options);
            root.send({ languages: root.languages });
        }
        stdout: SplitParser {
            onRead: line => {
                const message = JSON.parse(line);
                if (message.status !== undefined) {
                    root.status = message.status;
                } else {
                    root.main = message.main;
                    root.words = message.words;
                }
            }
        }
        stderr: SplitParser { onRead: line => console.warn("writing:", line) }
        onExited: {
            root.words = [];
            if (root.isNeeded && root.tries < 4) {
                root.tries++;
                retry.start();
            }
        }
    }
}
