pragma Singleton
import QtQuick
import Quickshell

// Teclado para las piezas enfocables: las flechas pasan a la siguiente e Intro o Espacio la pulsan.
Singleton {
    function mover(pieza, evento, pulsar) {
        const adelante = evento.key === Qt.Key_Right || evento.key === Qt.Key_Down;
        if (adelante || evento.key === Qt.Key_Left || evento.key === Qt.Key_Up) {
            pieza.nextItemInFocusChain(adelante).forceActiveFocus();
        } else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(evento.key)) {
            // Mantener la tecla no cuenta como pulsar varias veces.
            if (!evento.isAutoRepeat) {
                pulsar();
            }
        } else {
            return;
        }
        evento.accepted = true;
    }
}
