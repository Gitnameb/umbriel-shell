pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brillo del monitor, por DDC. El monitor tarda en responder, así que se envía un cambio cada vez y siempre el último.
Singleton {
    id: raiz
    // De 0 a 1; negativo si el monitor no lo permite.
    property real valor: -1
    readonly property bool disponible: valor >= 0
    property int maximo: 100
    property int enviado: -1

    function leer() {
        if (!lectura.running && !escritura.running) {
            lectura.running = true;
        }
    }
    function poner(nuevo) {
        valor = Math.max(0, Math.min(1, nuevo));
        enviar();
    }
    function enviar() {
        const nivel = Math.round(valor * maximo);
        if (!escritura.running && nivel !== enviado) {
            enviado = nivel;
            escritura.command = ["ddcutil", "setvcp", "10", nivel];
            escritura.running = true;
        }
    }

    Process {
        id: lectura
        command: ["ddcutil", "--brief", "getvcp", "10"]
        stdout: StdioCollector {
            onStreamFinished: {
                // «VCP 10 C actual máximo»
                const datos = text.match(/^VCP 10 C (\d+) (\d+)/m);
                if (datos && !escritura.running) {
                    raiz.maximo = Number(datos[2]) || 100;
                    raiz.enviado = Number(datos[1]);
                    raiz.valor = raiz.enviado / raiz.maximo;
                }
            }
        }
    }
    Process {
        id: escritura
        onExited: raiz.enviar()
    }
}
