import QtQuick
import Quickshell.Io

// Code to scan with a phone (needs qrencode); it is not there without a text.
Rectangle {
    id: root
    property string text: ""
    // Image of the code, as a URL.
    property string code: ""

    function draw() {
        code = "";
        qrencode.running = false;
        if (text !== "") {
            qrencode.stdinEnabled = true;
            qrencode.running = true;
        }
    }
    // Later, once for changes that come together.
    onTextChanged: Qt.callLater(draw)
    visible: code !== ""
    width: 156
    height: 156
    radius: 14
    color: "white"

    Image {
        anchors { fill: parent; margins: 8 }
        source: root.code
        smooth: false
        fillMode: Image.PreserveAspectFit
    }
    Process {
        id: qrencode
        // The text goes through the input: anyone can read the arguments of a program.
        command: ["sh", "-c", "qrencode -t PNG -s 8 -m 2 -o - | base64 -w 0"]
        stdout: StdioCollector { onStreamFinished: root.code = text === "" || root.text === "" ? "" : `data:image/png;base64,${text}` }
        onStarted: {
            write(root.text);
            stdinEnabled = false;
        }
    }
}
