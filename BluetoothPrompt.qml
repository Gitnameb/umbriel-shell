import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Codes and permissions to pair Bluetooth devices, such as the code to type on a new keyboard, and to
// receive files. BlueZ asks for them through bluetooth-agent.py.
Scope {
    id: root
    // What is being asked, as the agent sends it, or the result: "done" or "failed".
    property var request: null
    property string deviceName: ""
    property string glyph: ""
    readonly property string type: request?.type ?? ""
    readonly property bool needsText: type === "pin" || type === "passkey"
    readonly property bool isQuestion: needsText || type === "confirm" || type === "authorize" || type === "file"
    readonly property bool canAccept: type === "pin" ? input.text !== "" : type === "passkey" ? /^\d{1,6}$/.test(input.text) : true
    // Whether the pairing was started here, and not by the other device.
    property bool startedHere: false
    // A device that was accepted, until it is paired.
    property var accepted: null

    function find(path) {
        return BluetoothDevices.all.find(d => d.dbusPath === path) ?? null;
    }
    function receive(message) {
        if (message.type === "cancel") {
            if (type !== "done" && type !== "failed" && (type === "file") === (message.subject === "file")) {
                request = null;
            }
            return;
        }
        if (message.type === "progress") {
            BluetoothDevices.receiving = message;
            return;
        }
        if (message.type === "received" || message.type === "receiveFailed") {
            BluetoothDevices.receiving = null;
            notify(message);
            return;
        }
        const device = message.type === "file" ? BluetoothDevices.all.find(d => d.address === message.address) ?? null
            : find(message.device);
        startedHere = device !== null && device === BluetoothDevices.pairingDevice;
        if (message.type === "authorize" && startedHere) {
            reply(message.id, true);
            return;
        }
        // The same code comes again with each key typed.
        if (message.type !== "display" || type !== "display") {
            input.text = "";
        }
        deviceName = device?.name ?? "";
        glyph = device ? BluetoothDevices.glyph(device) : "bluetooth";
        if (startedHere || message.type === "pin" || message.type === "passkey") {
            BluetoothDevices.aboutToAsk();
        }
        request = message;
        if (needsText) {
            input.forceActiveFocus();
        }
    }
    function notify(message) {
        const received = message.type === "received";
        const command = ["notify-send", "-a", "Bluetooth", "-i", "bluetooth"];
        const texts = [received ? Translations.t.fileReceived : Translations.t.fileNotReceived, message.name];
        // A click on the notification opens the file.
        Quickshell.execDetached(received
            ? ["sh", "-c", 'unset MALLOC_CONF; file=$1; shift; [ "$("$@")" = default ] && xdg-open "$file"', "sh", message.path,
                ...command, "-A", `default=${Translations.t.open}`, "--", ...texts]
            : [...command, "--", ...texts]);
    }
    function reply(id, accept, value) {
        agent.write(JSON.stringify({ id, accept, value }) + "\n");
    }
    function accept() {
        if (!canAccept) {
            return;
        }
        if (!startedHere && type !== "file") {
            accepted = find(request.device);
        }
        reply(request.id, true, input.text);
        request = null;
    }
    function dismiss() {
        if (isQuestion) {
            reply(request.id, false);
        }
        if (startedHere && (isQuestion || type === "display")) {
            BluetoothDevices.cancelPairing();
        } else if (type === "display") {
            find(request.device)?.cancelPair();
        }
        request = null;
    }

    // Nobody can ask for anything while Bluetooth is off.
    readonly property bool isNeeded: BluetoothDevices.isOn
    onIsNeededChanged: agent.running = isNeeded
    Component.onCompleted: agent.running = isNeeded
    Process {
        id: agent
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("bluetooth-agent.py")]
        stdout: SplitParser { onRead: line => root.receive(JSON.parse(line)) }
        stderr: SplitParser { onRead: line => console.warn("bluetooth-agent:", line) }
        onExited: agentRestart.start()
    }
    Timer { id: agentRestart; interval: 3000; onTriggered: agent.running = root.isNeeded }
    Connections {
        target: BluetoothDevices
        // Without a code, the list of devices already tells.
        function onPairingFinished(success) {
            if (root.startedHere) {
                root.request = { type: success ? "done" : "failed" };
                root.startedHere = false;
            }
        }
    }
    Connections {
        target: root.accepted
        function onPairedChanged() {
            // As with those paired from here.
            root.accepted.trusted = true;
            root.accepted = null;
        }
    }
    Connections {
        target: root.type === "display" && !root.startedHere ? root.find(root.request.device) : null
        function onPairedChanged() { root.request = null; }
    }
    Timer {
        running: root.type === "done"
        interval: 2000
        onTriggered: root.request = null
    }

    PanelWindow {
        visible: root.request !== null
        implicitWidth: 380
        implicitHeight: content.implicitHeight + 40
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
        PanelRegion { id: blurred; panel: panel }
        WlrLayershell.layer: WlrLayer.Overlay
        // A request from another device must not take what is being typed elsewhere.
        WlrLayershell.keyboardFocus: root.startedHere || root.needsText ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
        WlrLayershell.namespace: "shell-bluetooth-prompt"

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.dismiss()
            Rectangle {
                id: panel
                anchors.fill: parent
                radius: Theme.radius + 8
                color: Theme.panel
                border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
                PanelBorder { z: 1; radius: parent.radius }
            }
            Column {
                id: content
                layer.enabled: Appearance.hasTextShadow
                layer.effect: TextShadow {}
                x: 20
                y: 20
                width: parent.width - 40
                spacing: 14

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 60
                    height: 60
                    radius: 30
                    color: root.type === "done" ? Theme.accent : Theme.surface
                    Glyph {
                        anchors.centerIn: parent
                        size: 28
                        name: root.type === "done" ? "check" : root.glyph
                        color: root.type === "done" ? Theme.background : Theme.text
                    }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.deviceName
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: 16; weight: Font.DemiBold }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: Translations.t.pairingPrompts[root.type] ?? ""
                    color: Theme.mutedText
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                }
                Row {
                    visible: root.request?.code !== undefined
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 6
                    Repeater {
                        model: [...(root.request?.code ?? "")]
                        Rectangle {
                            required property string modelData
                            required property int index
                            width: 38
                            height: 48
                            radius: 10
                            color: Theme.surface
                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData
                                // Digits already typed on the keyboard.
                                color: parent.index < (root.request?.entered ?? 0) ? Theme.accent : Theme.text
                                font { family: Theme.fontFamily; pixelSize: 24; weight: Font.DemiBold }
                            }
                        }
                    }
                }
                Text {
                    visible: root.type === "file"
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: [root.request?.name ?? "", Translations.size(root.request?.size ?? 0)].filter(t => t !== "").join(" · ")
                    textFormat: Text.PlainText
                    elide: Text.ElideMiddle
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                }
                Rectangle {
                    visible: root.needsText
                    width: parent.width
                    height: 40
                    radius: 10
                    color: Theme.surface
                    border { width: input.activeFocus ? 2 : 0; color: Theme.accent }
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        horizontalAlignment: TextInput.AlignHCenter
                        verticalAlignment: TextInput.AlignVCenter
                        focus: root.needsText
                        activeFocusOnTab: true
                        clip: true
                        maximumLength: root.type === "passkey" ? 6 : 16
                        color: Theme.text
                        font { family: Theme.fontFamily; pixelSize: 18 }
                        onAccepted: root.accept()
                    }
                }
                Row {
                    id: buttons
                    readonly property real buttonWidth: root.isQuestion ? (width - spacing) / 2 : width
                    visible: root.type !== "done"
                    width: parent.width
                    spacing: 8
                    PageButton {
                        width: buttons.buttonWidth
                        glyph: "close"
                        label: root.type === "failed" ? Translations.t.close : Translations.t.cancel
                        onClicked: root.dismiss()
                    }
                    PageButton {
                        visible: root.isQuestion
                        width: buttons.buttonWidth
                        glyph: "check"
                        label: root.type === "file" ? Translations.t.receive : Translations.t.pair
                        opacity: root.canAccept ? 1 : 0.5
                        onClicked: root.accept()
                    }
                }
            }
        }
    }
}
