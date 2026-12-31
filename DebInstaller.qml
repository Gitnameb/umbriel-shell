import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The window that a double click on a .deb file opens. deb-install.py reads the file and installs it with apt.
Scope {
    id: scope
    property string file: ""
    // What is known of the file. Empty while it is read.
    property var about: ({})
    property bool isOpen: false
    // How the installation goes. It goes on by itself, even if the window is closed or the shell starts again.
    property var progress: ({})
    readonly property string step: progress.step ?? ""
    readonly property bool isBusy: ["asking", "preparing", "downloading", "installing"].includes(step)
    readonly property string helper: Quickshell.shellPath("deb-install.py")

    function open(path) {
        isOpen = true;
        // One at a time: it shows the one that is being installed.
        if (isBusy) {
            return;
        }
        progress = {};
        about = {};
        file = path;
        reader.exec([helper, "info", path]);
    }
    function install() {
        progress = { step: "asking" };
        Quickshell.execDetached([helper, "install", file, String((about.added?.length ?? 0) + (about.updated?.length ?? 0))]);
    }
    function versionText(version) {
        // Without what only matters to apt.
        return (version ?? "").replace(/^\d+:/, "");
    }
    onStepChanged: {
        if (!isOpen && (step === "done" || step === "failed")) {
            Quickshell.execDetached(["notify-send", "-a", about.name ?? "", "-i", about.icon || "package-x-generic", "--", about.name ?? "",
                step === "done" ? Translations.t.debDone : Translations.t.debFailed]);
        }
    }

    IpcHandler {
        target: "deb"
        function open(path: string): void { scope.open(path); }
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    scope.about = JSON.parse(text);
                } catch (error) {
                    scope.about = { problem: "broken" };
                }
            }
        }
    }
    FileView {
        id: state
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-deb/state.json`
        // Only while there is something to follow.
        watchChanges: scope.isBusy
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const read = JSON.parse(text());
                if (scope.isBusy && read.file === scope.file) {
                    scope.progress = read;
                }
            } catch (error) {}
        }
    }
    // The file is a new one each time, which can be missed.
    Timer {
        interval: 300
        repeat: true
        running: scope.isBusy
        onTriggered: state.reload()
    }

    LazyLoader {
        // The password is asked for in a window of its own.
        active: scope.isOpen && scope.step !== "asking"
        PanelWindow {
            id: root
            readonly property var about: scope.about
            readonly property string problem: about.problem ?? ""
            readonly property string kind: about.kind ?? ""
            readonly property bool isRead: about.problem !== undefined
            readonly property bool isDone: scope.step === "done"
            readonly property bool hasFailed: scope.step === "failed"
            readonly property bool canInstall: isRead && problem === "" && !scope.isBusy && !isDone
            readonly property var app: isDone && about.entry ? DesktopEntries.byId(about.entry) : null
            property bool isInTrash: false

            // The names of the first ones, and how many more there are.
            function few(names) {
                const all = names ?? [];
                return all.slice(0, 4).join(", ") + (all.length > 4 ? ` +${all.length - 4}` : "");
            }
            function close() {
                scope.isOpen = false;
            }
            function accept() {
                if (canInstall) {
                    scope.install();
                } else if (app) {
                    Apps.open(app);
                    close();
                } else if (!scope.isBusy && isRead) {
                    close();
                }
            }

            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            BackgroundEffect.blurRegion: Appearance.hasBackdrop ? blurred : null
            PanelRegion { id: blurred; panel: panel }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "shell-deb"

            Process {
                id: trash
                onExited: code => root.isInTrash = code === 0
            }

            component Label: Text {
                width: parent.width
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            component Fact: Item {
                property alias name: name.text
                property alias value: value.text
                property alias wrapMode: value.wrapMode
                visible: value.text !== ""
                width: parent.width
                height: Math.max(20, value.implicitHeight + 3)
                Label { id: name; width: implicitWidth }
                Label {
                    id: value
                    x: name.width + 12
                    width: parent.width - x
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.NoWrap
                    elide: Text.ElideMiddle
                    color: Theme.text
                }
            }

            // Clicks outside do nothing, as in the window of the password.
            MouseArea { anchors.fill: parent }
            Rectangle {
                id: panel
                anchors.centerIn: parent
                width: 400
                height: content.implicitHeight + 36
                radius: Theme.radius + 4
                color: Theme.panel
                border { width: Theme.panelBorderWidth; color: Theme.panelBorder }
                PanelBorder { z: 1; radius: parent.radius }
                focus: true
                Keys.onEscapePressed: root.close()
                Keys.onReturnPressed: root.accept()
                Keys.onEnterPressed: root.accept()

                Column {
                    id: content
                    layer.enabled: Appearance.hasTextShadow
                    layer.effect: TextShadow {}
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 12

                    Item {
                        width: parent.width
                        height: 52
                        Image {
                            visible: status === Image.Ready
                            width: 52
                            height: 52
                            sourceSize: Qt.size(104, 104)
                            fillMode: Image.PreserveAspectFit
                            source: root.about.icon ? `file://${root.about.icon}` : ""
                        }
                        Rectangle {
                            visible: !root.about.icon
                            width: 52
                            height: 52
                            radius: 14
                            color: Theme.surface
                            Glyph { anchors.centerIn: parent; name: "window"; size: 26 }
                        }
                        Column {
                            x: 66
                            width: parent.width - x
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Label {
                                text: root.about.name || scope.file.split("/").pop()
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                                color: Theme.text
                                font { pixelSize: 17; weight: Font.DemiBold }
                            }
                            Label {
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                                text: !root.isRead ? Translations.t.debReading
                                    : root.isDone ? (root.kind === "update" ? Translations.t.debUpdated : Translations.t.debInstalled).arg(scope.versionText(root.about.version))
                                    : root.kind === "update" || root.kind === "older" ? `${scope.versionText(root.about.installed)}  →  ${scope.versionText(root.about.version)}`
                                    : root.about.version ? Translations.t.debVersion.arg(scope.versionText(root.about.version)) : ""
                            }
                        }
                    }

                    // Before.
                    Label {
                        visible: root.canInstall && !root.hasFailed && text !== ""
                        text: root.about.about ?? ""
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        color: Theme.text
                    }
                    Label {
                        visible: root.canInstall && !root.hasFailed && text !== ""
                        text: root.kind === "older" ? Translations.t.debOlder : root.kind === "same" ? Translations.t.debSame : ""
                        color: root.kind === "older" ? Theme.warning : Theme.mutedText
                    }
                    Rectangle {
                        visible: root.canInstall && !root.hasFailed
                        width: parent.width
                        height: facts.implicitHeight + 20
                        radius: 14
                        color: Theme.surface
                        Column {
                            id: facts
                            x: 14
                            y: 10
                            width: parent.width - 28
                            Fact { name: Translations.t.debSize; value: root.about.size ? Translations.size(root.about.size) : "" }
                            Fact {
                                name: Translations.t.debAdded
                                value: root.about.added?.length ? (root.about.added.length === 1 ? Translations.t.debOnePackage : Translations.t.debPackages.arg(root.about.added.length)).arg(Translations.size(root.about.addedSize)) : ""
                            }
                            Fact { name: Translations.t.debAlsoUpdates; value: root.few(root.about.updated); wrapMode: Text.Wrap }
                            Fact { name: Translations.t.debFile; value: scope.file.split("/").pop() }
                        }
                    }
                    Label { visible: root.canInstall && !root.hasFailed; text: Translations.t.debTrust; font.pixelSize: 11 }

                    // Meanwhile.
                    Rectangle {
                        visible: scope.isBusy
                        width: parent.width
                        height: 8
                        radius: 4
                        color: Theme.highlight
                        Rectangle {
                            width: Math.max(8, parent.width * (scope.progress.progress ?? 0))
                            height: 8
                            radius: 4
                            color: Theme.accent
                            Behavior on width { NumberAnimation { duration: 200 } }
                        }
                    }
                    Item {
                        visible: scope.isBusy
                        width: parent.width
                        height: 20
                        Label {
                            width: parent.width - 48
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                            text: {
                                const { step, package: name, number, total } = scope.progress;
                                if (step === "downloading") {
                                    return Translations.t.debDownloading.arg(name) + (total > 1 ? ` (${number}/${Math.max(number, total)})` : "");
                                }
                                return step === "installing" && name ? Translations.t.debInstalling.arg(name === root.about.package ? root.about.name : name) : Translations.t.debPreparing;
                            }
                        }
                        Label { text: `${Math.round((scope.progress.progress ?? 0) * 100)}%`; horizontalAlignment: Text.AlignRight; color: Theme.text }
                    }
                    Label { visible: scope.isBusy; text: Translations.t.debCanClose; font.pixelSize: 11 }

                    // After.
                    Row {
                        visible: root.isDone
                        spacing: 8
                        Glyph { name: "check"; color: Theme.accentText }
                        Label { width: implicitWidth; color: Theme.text; text: root.app ? Translations.t.debInMenu : Translations.t.debDone }
                    }

                    // What went wrong, or what does not let it be installed.
                    Label {
                        visible: text !== ""
                        color: Theme.warning
                        text: root.hasFailed ? Translations.t.debFailed
                            : ({ broken: Translations.t.debBroken, machine: Translations.t.debMachine, removes: Translations.t.debRemoves, missing: Translations.t.debMissing, refused: Translations.t.debRefused })[root.problem] ?? ""
                    }
                    Label {
                        visible: text !== ""
                        maximumLineCount: 8
                        elide: Text.ElideRight
                        color: Theme.text
                        text: (root.hasFailed ? scope.progress.errors : root.about.details)?.join(root.problem === "removes" ? ", " : "\n") ?? ""
                    }
                    Label { visible: root.problem !== ""; text: Translations.t.debNothingChanged }
                    // A failure does not undo what was brought for it.
                    Label {
                        readonly property string added: root.few(scope.progress.added)
                        readonly property string updated: root.few(scope.progress.updated)
                        visible: root.hasFailed
                        text: [added ? Translations.t.debAddedStays.arg(added) : "", updated ? Translations.t.debUpdatedStays.arg(updated) : ""].filter(line => line).join("\n")
                            || Translations.t.debNothingElse
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: 6
                        ShellButton {
                            visible: root.isDone
                            height: 34
                            enabled: !root.isInTrash
                            textColor: enabled ? Theme.text : Theme.mutedText
                            text: root.isInTrash ? Translations.t.debInTrash : Translations.t.debToTrash
                            onClicked: trash.exec(["gio", "trash", "--", scope.file])
                        }
                        ShellButton { height: 34; text: root.canInstall ? Translations.t.cancel : Translations.t.close; onClicked: root.close() }
                        PillButton {
                            visible: root.canInstall || root.app !== null
                            height: 34
                            radius: 17
                            isMain: true
                            text: !root.canInstall ? Translations.t.open : root.hasFailed ? Translations.t.adminTryAgain
                                : ({ update: Translations.t.debUpdate, same: Translations.t.debReinstall, older: Translations.t.debInstallOlder })[root.kind] ?? Translations.t.debInstall
                            onClicked: root.accept()
                        }
                    }
                }
            }
        }
    }
}
