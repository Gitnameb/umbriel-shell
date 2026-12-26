import QtQuick
import Quickshell
import Quickshell.Wayland

// Pide la contraseña de una red. Es una ventana aparte, y no parte del menú, para quedarse con todo el teclado: así
// lo que se escribe no puede acabar en otra aplicación.
PanelWindow {
    id: raiz
    property var red: null
    property bool fallida: false
    signal aceptada(var red, string clave)

    function pedir(nueva, error) {
        campo.text = "";
        fallida = error;
        red = nueva;
    }

    visible: red !== null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell-clave-wifi"

    MouseArea { anchors.fill: parent; onClicked: raiz.red = null }

    Rectangle {
        anchors.centerIn: parent
        width: 360
        height: contenido.implicitHeight + 36
        radius: Tema.radio + 4
        color: Tema.fondo
        border { width: 1; color: Tema.resaltado }
        MouseArea { anchors.fill: parent }

        Column {
            id: contenido
            x: 18
            y: 18
            width: parent.width - 36
            spacing: 12
            Row {
                spacing: 8
                Simbolo { nombre: "wifi-3" }
                Text {
                    width: contenido.width - 26
                    text: raiz.red?.name ?? ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Tema.texto
                    font { family: Tema.letra; pixelSize: 15 }
                }
            }
            Rectangle {
                width: parent.width
                height: 34
                radius: Tema.radio
                color: Tema.superficie
                border { width: 1; color: raiz.fallida ? Tema.aviso : Tema.resaltado }
                TextInput {
                    id: campo
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    verticalAlignment: TextInput.AlignVCenter
                    focus: true
                    clip: true
                    echoMode: TextInput.Password
                    color: Tema.texto
                    font { family: Tema.letra; pixelSize: Tema.tamano }
                    Keys.onEscapePressed: raiz.red = null
                    // Las claves WPA tienen 8 caracteres como mínimo.
                    onAccepted: {
                        if (text.length >= 8) {
                            const red = raiz.red;
                            raiz.red = null;
                            raiz.aceptada(red, text);
                            text = "";
                        }
                    }
                    Text {
                        visible: campo.text === ""
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: Textos.t.clave
                        color: Tema.textoSuave
                        font: campo.font
                    }
                }
            }
            Text {
                visible: raiz.fallida
                text: Textos.t.claveFallida
                color: Tema.aviso
                font { family: Tema.letra; pixelSize: Tema.tamano }
            }
            Row {
                anchors.right: parent.right
                spacing: 4
                Boton { texto: Textos.t.cancelar; onPulsado: raiz.red = null }
                Boton {
                    texto: Textos.t.conectar
                    enabled: campo.text.length >= 8
                    colorTexto: enabled ? Tema.acento : Tema.textoSuave
                    onPulsado: campo.accepted()
                }
            }
        }
    }
}
