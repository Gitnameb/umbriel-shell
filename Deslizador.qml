import QtQuick

// Control deslizante con su icono. Se arrastra, o se ajusta con la rueda o las flechas laterales.
Item {
    id: raiz
    property real valor: 0
    property bool apagado: false
    property alias simbolo: icono.simbolo
    signal movido(real nuevo)
    signal iconoPulsado()

    function sumar(pasos) {
        movido(Math.max(0, Math.min(1, valor + pasos * 0.05)));
    }

    implicitWidth: 320
    implicitHeight: 36
    activeFocusOnTab: true
    Keys.onPressed: evento => {
        if (evento.key === Qt.Key_Left || evento.key === Qt.Key_Right) {
            sumar(evento.key === Qt.Key_Right ? 1 : -1);
            evento.accepted = true;
        } else {
            Teclas.mover(raiz, evento, () => raiz.iconoPulsado());
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Tema.radio
        color: "transparent"
        border { width: raiz.activeFocus ? 2 : 0; color: Tema.acento }
    }
    Boton {
        id: icono
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        margen: 5
        colorTexto: raiz.apagado ? Tema.textoSuave : Tema.texto
        onPulsado: raiz.iconoPulsado()
    }
    Item {
        id: carril
        anchors { left: icono.right; leftMargin: 8; right: cifra.left; rightMargin: 6 }
        height: parent.height
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: Tema.resaltado
            Rectangle {
                width: parent.width * raiz.valor
                height: parent.height
                radius: 3
                color: raiz.apagado ? Tema.textoSuave : Tema.acento
            }
        }
        Rectangle {
            x: (parent.width - width) * raiz.valor
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: raiz.apagado ? Tema.textoSuave : Tema.texto
        }
        MouseArea {
            anchors.fill: parent
            function llevar(x) {
                raiz.movido(Math.max(0, Math.min(1, (x - 8) / (width - 16))));
            }
            onPressed: evento => llevar(evento.x)
            onPositionChanged: evento => llevar(evento.x)
            onWheel: evento => raiz.sumar(evento.angleDelta.y > 0 ? 1 : -1)
        }
    }
    Text {
        id: cifra
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        width: 36
        horizontalAlignment: Text.AlignRight
        text: `${Math.round(raiz.valor * 100)}%`
        color: Tema.textoSuave
        font { family: Tema.letra; pixelSize: 11 }
    }
}
