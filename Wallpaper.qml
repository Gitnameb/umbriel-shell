import QtQuick
import Quickshell
import Quickshell.Wayland

// Background: the chosen image, or a gradient without one.
PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "shell-wallpaper"
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#23263a" }
            GradientStop { position: 1; color: "#101016" }
        }
    }
    Image {
        anchors.fill: parent
        source: Settings.wallpaper === "" ? "" : `file://${Settings.wallpaper.split("/").map(encodeURIComponent).join("/")}`
        // Loaded at the size of the screen: a large image would only take up memory.
        sourceSize: Qt.size(root.width * root.devicePixelRatio, root.height * root.devicePixelRatio)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Menus.close()
    }
}
