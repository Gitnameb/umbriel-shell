pragma Singleton
import QtQuick
import Quickshell

// Colores y medidas de toda la shell. Los colores siguen a los de Umbriel.
Singleton {
    readonly property color fondo: "#141419"
    readonly property color superficie: "#1f1f27"
    readonly property color resaltado: "#32323e"
    readonly property color texto: "#e8e8ea"
    readonly property color textoSuave: "#8a8a92"
    readonly property color acento: "#7aa3ff"
    readonly property color aviso: "#ff6b6b"
    readonly property string letra: "Inter Variable"
    readonly property int tamano: 13
    readonly property int altoBarra: 38
    readonly property int radio: 8
}
