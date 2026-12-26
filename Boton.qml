import QtQuick

// Pieza pulsable común de la barra y los menús.
Rectangle {
    id: raiz
    property string texto: ""
    property string icono: ""
    // Icono propio de Simbolo.qml, del color del texto.
    property string simbolo: ""
    property bool activo: false
    property color colorTexto: Tema.texto
    property int anchoMaximo: 220
    property int margen: 8
    property alias botones: raton.acceptedButtons
    // Si se puede llegar con Tab o las flechas.
    property bool enfocable: false
    readonly property bool encima: raton.containsMouse
    signal pulsado(var evento)
    signal rueda(int pasos)

    implicitHeight: 28
    implicitWidth: Math.min(anchoMaximo, fila.implicitWidth + 2 * margen)
    radius: Tema.radio
    color: activo || raton.containsMouse ? Tema.resaltado : "transparent"
    border { width: activeFocus ? 2 : 0; color: Tema.acento }
    activeFocusOnTab: enfocable && enabled
    Keys.onPressed: evento => Teclas.mover(raiz, evento, () => raiz.pulsado({ button: Qt.LeftButton }))

    Row {
        id: fila
        anchors.verticalCenter: parent.verticalCenter
        x: raiz.margen
        spacing: 7
        Image {
            visible: raiz.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: raiz.icono
            width: 18
            height: 18
            sourceSize: Qt.size(36, 36)
        }
        Simbolo {
            visible: raiz.simbolo !== ""
            anchors.verticalCenter: parent.verticalCenter
            nombre: raiz.simbolo
            color: raiz.colorTexto
        }
        Text {
            visible: raiz.texto !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, raiz.anchoMaximo - (raiz.icono !== "" || raiz.simbolo !== "" ? 41 : 16))
            text: raiz.texto
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: raiz.colorTexto
            font.family: Tema.letra
            font.pixelSize: Tema.tamano
        }
    }
    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        onClicked: evento => raiz.pulsado(evento)
        onWheel: evento => raiz.rueda(evento.angleDelta.y > 0 ? 1 : -1)
    }
}
