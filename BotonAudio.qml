import QtQuick
import Quickshell.Services.Pipewire

// Volumen o micrófono: el clic silencia y la rueda ajusta.
Boton {
    id: raiz
    required property var nodo
    property bool entrada: false
    readonly property var audio: nodo?.audio ?? null
    readonly property bool mudo: audio?.muted ?? false
    readonly property int nivel: Math.round((audio?.volume ?? 0) * 100)

    PwObjectTracker { objects: [raiz.nodo] }
    visible: audio !== null
    simbolo: entrada ? (mudo ? "microfono-mudo" : "microfono")
        : mudo ? "volumen-mudo" : nivel === 0 ? "volumen-0" : nivel < 50 ? "volumen-1" : "volumen-2"
    texto: entrada || mudo ? "" : `${nivel}%`
    colorTexto: mudo ? Tema.textoSuave : Tema.texto
    onPulsado: audio.muted = !audio.muted
    onRueda: pasos => audio.volume = Math.max(0, Math.min(1, audio.volume + pasos * 0.05))

    Etiqueta {
        ancla: raiz
        visible: raiz.encima
        texto: `${raiz.entrada ? Textos.t.microfono : Textos.t.volumen}: ${raiz.mudo ? Textos.t.silencio : raiz.nivel + "%"}`
    }
}
