import QtQuick
import Quickshell

// Texto pequeño encima de un elemento de la barra al pasar el ratón.
PopupWindow {
    id: raiz
    required property Item ancla
    property string texto: ""

    anchor.item: ancla
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.margins.top: -8
    color: "transparent"
    implicitWidth: letrero.width + 20
    implicitHeight: letrero.implicitHeight + 12
    // No debe quitarle el ratón al elemento que la muestra.
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: Tema.radio
        color: Tema.superficie
        border { width: 1; color: Tema.resaltado }
        Text {
            id: letrero
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 400)
            text: raiz.texto
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Tema.texto
            font { family: Tema.letra; pixelSize: Tema.tamano }
        }
    }
}
