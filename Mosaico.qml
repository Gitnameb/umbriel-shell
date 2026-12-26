import QtQuick

// Ajuste rápido: el clic lo cambia y la flecha, si la tiene, abre más opciones.
Rectangle {
    id: raiz
    property string simbolo: ""
    property string titulo: ""
    property string estado: ""
    property bool activo: false
    property bool conFlecha: false
    readonly property color tinta: activo ? Tema.fondo : Tema.texto
    signal pulsado()
    signal ampliado(bool conTeclado)

    function enfocarFlecha() {
        flecha.forceActiveFocus();
    }

    implicitWidth: 156
    implicitHeight: 56
    radius: 14
    color: activo ? (raton.containsMouse ? Qt.lighter(Tema.acento, 1.1) : Tema.acento)
        : raton.containsMouse ? Tema.resaltado : Tema.superficie
    border { width: activeFocus ? 2 : 0; color: activo ? Tema.texto : Tema.acento }
    activeFocusOnTab: true
    Keys.onPressed: evento => Teclas.mover(raiz, evento, () => raiz.pulsado())

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        onClicked: raiz.pulsado()
    }
    Simbolo {
        id: dibujo
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        lado: 20
        nombre: raiz.simbolo
        color: raiz.tinta
    }
    Column {
        anchors { left: dibujo.right; leftMargin: 10; right: parent.right; rightMargin: raiz.conFlecha ? 30 : 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        component Linea: Text {
            width: parent.width
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: raiz.tinta
            font { family: Tema.letra; pixelSize: Tema.tamano }
        }
        Linea { text: raiz.titulo; font.weight: Font.DemiBold }
        Linea { text: raiz.estado; font.pixelSize: 11; opacity: 0.75 }
    }
    Rectangle {
        id: flecha
        visible: raiz.conFlecha
        anchors { right: parent.right; rightMargin: 3; verticalCenter: parent.verticalCenter }
        width: 26
        height: parent.height - 10
        radius: 10
        color: zona.containsMouse ? Qt.alpha(raiz.tinta, 0.15) : "transparent"
        border { width: activeFocus ? 2 : 0; color: raiz.activo ? Tema.texto : Tema.acento }
        activeFocusOnTab: true
        Keys.onPressed: evento => Teclas.mover(flecha, evento, () => raiz.ampliado(true))
        Simbolo { anchors.centerIn: parent; lado: 16; nombre: "adelante"; color: raiz.tinta }
        MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; onClicked: raiz.ampliado(false) }
    }
}
