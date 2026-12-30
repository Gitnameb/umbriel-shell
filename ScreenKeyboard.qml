pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// On-screen keyboard: what it shows and what each key does. ScreenKeyboardPanel.qml draws it and screen-keyboard.py presses the
// keys in the programs, which notice no difference with a real one.
Singleton {
    id: root
    property bool isOpen: false
    // It could not be started.
    property bool failed: false
    // Name of the screen where it was opened: it does not jump to another one while in use.
    property string output: ""
    // Space it takes above the bar, and up to where it reaches from the bottom of the screen.
    property int reservedHeight: 0
    property int coveredHeight: 0
    // Windows of the shell over the whole screen, such as the launcher: meanwhile it goes back to the bottom, not to be under them.
    property int covers: 0
    readonly property bool isFloating: Settings.screenKeyboardFloats && covers === 0
    // From 0 to 1, where 1 takes the whole width.
    readonly property real size: Settings.screenKeyboardSize
    // In a window that types by itself, such as the lock screen: the keys are told here and nothing else gets them.
    property bool isOwn: false
    signal typed(var order)
    // As screen-keyboard.py describes it.
    property var keys: null

    // "letters" or "symbols".
    property string page: "letters"
    // What was copied is over the keys, to paste it.
    property bool showsClipboard: false
    onIsOpenChanged: showsClipboard = false
    signal settingsRequested()
    // The row with Escape, Tab and the modifiers. In the lock screen it has no use.
    readonly property bool hasTools: Settings.screenKeyboardHasTools && !isOwn
    // The last characters typed here in a row, for what depends on them.
    property string recent: ""
    readonly property bool isTerminal: Apps.ofWindow(Umbriel.windows.find(w => w.active)?.app_id)?.categories.includes("TerminalEmulator") ?? false
    readonly property bool helps: Settings.screenKeyboardHelps && !isOwn && !isTerminal
    // Turns the numbers into F1 to F12, the arrows into Home, End and pages, and the backspace into Delete.
    property bool hasFunctions: false
    // 1 for the next key only, 2 until pressed again.
    property var held: ({})
    readonly property bool isUpper: (held.shift ?? 0) > 0
    property double lastModifierTime: 0
    property string lastModifier: ""

    // The rows from top to bottom. A key has an action to do, what it shows (label or glyph) and, optionally, its width in keys,
    // a role for its color, others to choose from on holding it, and whether it repeats.
    readonly property var rows: {
        if (!keys) {
            return [];
        }
        // Holding a letter gives its accents and then a symbol, which is the one in its corner.
        const corners = [`%\\|=[]<>{}`, `@#${keys.symbols[0][2][0]}_&-+()*`, `"':;!?/`];
        const letter = ([lower, upper, others], symbol) => Object.assign(character(isUpper ? upper : lower, lower, [...others.map(o => o[isUpper ? 1 : 0]), ...(symbol ? [symbol] : [])]), { corner: symbol });
        const symbol = ([text, _, others]) => character(text, text, others.map(o => o[0]));
        const top = hasFunctions ? Array.from({ length: 12 }, (_, i) => special(`F${i + 1}`, { label: `F${i + 1}` }))
            : page === "letters" && keys.top.length > 0 ? keys.top.map((key, i) => letter(key, keys.digits[i]?.[0])) : keys.digits.map(symbol);
        const erase = hasFunctions ? special("Delete", { label: Translations.t.deleteKey, repeats: true, width: 1.5 })
            : special("BackSpace", { glyph: "backspace", repeats: true, width: 1.5 });
        const isLetters = page === "letters";
        const [first, second, third] = isLetters ? keys.letters.map((row, r) => row.map((key, i) => letter(key, corners[r][i]))) : keys.symbols.map(row => row.map(symbol));
        const [comma, period] = keys.punctuation.map(symbol);
        return [
            toolRow,
            top,
            first,
            second,
            [...(isLetters ? [modifier("shift", { glyph: "shift", width: 1.5 })] : []), ...third, erase],
            [
                { action: "page", role: "function", label: isLetters ? "?123" : "ABC", width: 1.5 },
                ...(Keyboard.chosen.length > 1 ? [{ action: "layout", role: "function", glyph: "globe", width: 1 }] : []),
                comma,
                { action: "text", text: " ", label: Keyboard.name(layout), role: "space", width: 5 },
                period,
                special("Return", { glyph: "enter", role: "main", width: 1.5 })
            ]
        ];
    }
    readonly property var toolRow: [
        special("Escape", { label: "Esc" }),
        special("Tab", { label: "Tab" }),
        modifier("ctrl", { label: "Ctrl" }),
        modifier("alt", { label: "Alt" }),
        modifier("super", { label: "Super" }),
        { action: "functions", role: "function", label: "Fn", active: hasFunctions },
        ...(hasFunctions ? [["Home", Translations.t.homeKey], ["Page_Down", Translations.t.pageDownKey], ["Page_Up", Translations.t.pageUpKey],
            ["End", Translations.t.endKey]].map(([key, label]) => special(key, { label, repeats: key.startsWith("Page") }))
            : [["Left", "chevron-left"], ["Down", "chevron-down"], ["Up", "chevron-up"], ["Right", "chevron-right"]]
            .map(([key, glyph]) => special(key, { glyph, repeats: true })))
    ]

    function character(label, text, others) {
        // The ones that are written over another need one to be seen.
        return { action: "text", label: keys.marks.includes(label) ? `◌${label}` : label, typed: label, text, role: "character", others };
    }
    function special(key, more) {
        return Object.assign({ action: "key", key, role: "function" }, more);
    }
    function modifier(name, more) {
        return Object.assign({ action: "modifier", name, role: "function", active: (held[name] ?? 0) > 0, locked: held[name] === 2 }, more);
    }

    // Opened by a text field, so it closes with it. One opened by hand stays.
    property bool followsField: false
    Connections {
        target: Umbriel
        function onTextFieldPressed() { opening.restart(); }
    }
    // The press can be known here before it reaches the launcher, which moves when the keyboard opens.
    Timer {
        id: opening
        interval: 60
        onTriggered: {
            if (!root.isOpen) {
                root.open();
                root.followsField = true;
            }
        }
    }
    // Going from one field to another leaves none in between.
    Timer {
        interval: 250
        running: root.isOpen && root.followsField && !Umbriel.hasTextField
        onTriggered: root.isOpen = false
    }

    // Without a name, on the screen in use.
    function toggle(screenName) {
        if (isOpen) {
            isOpen = false;
        } else {
            open(screenName);
        }
    }
    function open(screenName) {
        followsField = false;
        agent.running = true;
        output = screenName || Umbriel.focusedOutput;
        page = "letters";
        recent = "";
        hasFunctions = false;
        held = {};
        failed = false;
        isOpen = true;
    }
    // choice: one of the others of the key, instead of its own.
    function press(key, choice) {
        if (key.action === "text") {
            const names = active();
            // With only the shift it is another character; with the rest it is a shortcut, which wants the key itself.
            const isPlain = names.every(name => name === "shift");
            const text = choice ?? (isPlain ? key.typed ?? key.text : key.text);
            release();
            if (isPlain) {
                write(text);
            } else {
                recent = "";
                send({ text, modifiers: names });
            }
        } else if (key.action === "key") {
            recent = key.key === "BackSpace" && active().length === 0 ? recent.slice(0, -1) : "";
            send({ key: key.key, modifiers: active() });
            // Moving and erasing are done several times in a row, such as with the shift to select.
            if (!key.repeats) {
                release();
            }
        } else if (key.action === "modifier") {
            pressModifier(key.name);
        } else if (key.action === "page") {
            page = page === "letters" ? "symbols" : "letters";
        } else if (key.action === "functions") {
            hasFunctions = !hasFunctions;
        } else if (key.action === "layout") {
            Keyboard.next();
        }
    }
    property double lastSpaceTime: 0
    // Two spaces in a row after a word are a period, and a capital letter follows the end of a sentence.
    function write(text) {
        const isDouble = helps && text === " " && Date.now() - lastSpaceTime < 500 && /[^\s.,:;!?¿¡] $/.test(recent);
        lastSpaceTime = text === " " && !isDouble ? Date.now() : 0;
        if (isDouble) {
            Writing.send({ punctuation: true });
            send({ key: "BackSpace", modifiers: [] });
            send({ text: ".", modifiers: [] });
            recent = `${recent.slice(0, -1)}.`;
        }
        send({ text, modifiers: [] });
        recent = (recent + text).slice(-20);
        // Not after "..." or a number, as in "3. ".
        if (helps && /[^\s.\d][.!?] $/.test(recent) && !held.shift) {
            held = Object.assign({}, held, { shift: 1 });
        }
    }
    // Sliding along the space bar moves the cursor.
    function moveCursor(steps) {
        recent = "";
        for (let i = 0; i < Math.abs(steps); i++) {
            send({ key: steps < 0 ? "Left" : "Right", modifiers: active() });
        }
    }
    // Sliding to the left from the backspace.
    function eraseWord() {
        recent = "";
        send({ key: "BackSpace", modifiers: [isTerminal ? "alt" : "ctrl"] });
    }
    function choose(word) {
        Writing.choose(word);
        recent = `${word} `;
        release();
    }
    function paste(entry) {
        recent = "";
        showsClipboard = false;
        pasting.target = Clipboard;
        Clipboard.copy(entry.id);
    }
    Connections {
        id: pasting
        target: null
        function onCopied() {
            target = null;
            root.send({ paste: root.isTerminal ? "terminal" : "" });
        }
    }
    function pressModifier(name) {
        const isDouble = lastModifier === name && Date.now() - lastModifierTime < 400;
        lastModifier = name;
        lastModifierTime = Date.now();
        const before = held[name] ?? 0;
        // Twice in a row it stays on, except Super, which is a key of its own: it opens the launcher.
        const isTap = before === 1 && isDouble;
        if (isTap && name === "super") {
            send({ key: "super", modifiers: [] });
        }
        held = Object.assign({}, held, { [name]: before === 0 ? 1 : isTap && name !== "super" ? 2 : 0 });
    }
    function active() {
        return ["ctrl", "alt", "super", "shift"].filter(name => held[name] > 0);
    }
    function release() {
        if (Object.values(held).includes(1)) {
            const locked = {};
            Object.keys(held).filter(name => held[name] === 2).forEach(name => locked[name] = 2);
            held = locked;
        }
    }
    function send(order) {
        if (isOwn && !("layout" in order)) {
            typed(order);
        } else if (agent.running) {
            agent.write(`${JSON.stringify(order)}\n`);
        }
    }

    // The one in use, to draw its letters and to press its keys.
    readonly property string layout: Keyboard.current || Settings.keyboardLayout || configured
    // Without a real keyboard, Umbriel does not tell any layout in use.
    property string configured: ""
    Component.onCompleted: Umbriel.getConfig("input.keyboard.layout", value => configured = (value ?? "").split(",")[0])
    function useLayout() {
        const parts = (layout || "us").match(/^([^(]*)\(?([^)]*)/);
        send({ layout: parts[1], variant: parts[2] });
    }
    onLayoutChanged: useLayout()
    // While it opens by itself, the keys stay ready: without a real keyboard, taking them away makes some programs leave the
    // text field, and it could not be opened again from it.
    readonly property bool keepsKeys: isOpen || Settings.screenKeyboardOpensOnFields
    onKeepsKeysChanged: agent.running = keepsKeys
    Process {
        id: agent
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("screen-keyboard.py")]
        onStarted: root.useLayout()
        stdout: SplitParser { onRead: line => root.keys = JSON.parse(line) }
        stderr: SplitParser { onRead: line => console.warn("screen-keyboard:", line) }
        onExited: {
            // Not when it is closed.
            if (root.isOpen) {
                root.failed = true;
                root.isOpen = false;
            }
        }
    }
}
