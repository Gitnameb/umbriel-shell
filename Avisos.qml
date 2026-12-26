pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Avisos recibidos. Los emergentes se quitan solos, pero siguen en la lista hasta que se abren o se borran, o hasta
// que los retira la aplicación que los envió.
Singleton {
    id: raiz
    readonly property int maximo: 50
    readonly property var todos: servidor.trackedNotifications.values
    readonly property var emergentes: todos.filter(a => estado.emergentes.includes(a.id))
    readonly property int sinVer: todos.filter(a => estado.sinVer.includes(a.id)).length
    property alias noMolestar: guardado.noMolestar
    // Los más recientes, primero.
    readonly property var recientes: [...todos].sort((a, b) => (estado.horas[b.id] ?? 0) - (estado.horas[a.id] ?? 0) || b.id - a.id)
    // Con la lista a la vista no hace falta mostrar el emergente.
    property bool listaAbierta: false

    onListaAbiertaChanged: {
        estado.emergentes = [];
        estado.sinVer = [];
    }

    function hora(aviso) {
        const fecha = new Date(estado.horas[aviso.id] ?? Date.now());
        const hoy = fecha.toDateString() === new Date().toDateString();
        return Qt.locale().toString(fecha, hoy ? "HH:mm" : "ddd HH:mm");
    }
    function ocultar(aviso) {
        estado.emergentes = estado.emergentes.filter(id => id !== aviso.id);
        if (aviso.transient) {
            aviso.expire();
        }
    }
    function abrir(aviso) {
        const accion = aviso.actions.find(a => a.identifier === "default");
        const seQueda = aviso.resident;
        // Ejecutar una acción ya cierra el aviso, salvo que pida quedarse.
        accion?.invoke();
        if (!accion || seQueda) {
            aviso.dismiss();
        }
    }
    function borrarTodos() {
        for (const aviso of [...todos]) {
            aviso.dismiss();
        }
    }
    function anotar(aviso) {
        const vivos = todos.map(a => a.id);
        const con = lista => [...lista.filter(id => id !== aviso.id && vivos.includes(id)), aviso.id];
        const horas = { [aviso.id]: Date.now() };
        for (const id of vivos) {
            horas[id] = horas[id] ?? estado.horas[id];
        }
        estado.horas = horas;
        if (listaAbierta) {
            return;
        }
        estado.sinVer = con(estado.sinVer);
        if (!noMolestar || aviso.urgency === NotificationUrgency.Critical) {
            estado.emergentes = con(estado.emergentes);
        }
    }

    QtObject {
        id: estado
        property var emergentes: []
        property var sinVer: []
        property var horas: ({})
        onEmergentesChanged: guardado.emergentes = JSON.stringify(emergentes)
        onSinVerChanged: guardado.sinVer = JSON.stringify(sinVer)
        onHorasChanged: guardado.horas = JSON.stringify(horas)
    }
    // Lo que debe sobrevivir a una recarga de la shell. Como texto, porque las listas no se conservan.
    PersistentProperties {
        id: guardado
        reloadableId: "avisos"
        property bool noMolestar: false
        property string emergentes: "[]"
        property string sinVer: "[]"
        property string horas: "{}"
        onReloaded: {
            const [e, s, h] = [emergentes, sinVer, horas].map(t => JSON.parse(t));
            estado.emergentes = e;
            estado.sinVer = s;
            estado.horas = h;
        }
    }
    NotificationServer {
        id: servidor
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: aviso => {
            aviso.tracked = true;
            if (!aviso.lastGeneration) {
                raiz.anotar(aviso);
                if (raiz.todos.length > raiz.maximo) {
                    raiz.todos[0].dismiss();
                }
            }
        }
    }
    // Una aplicación puede cambiar un aviso ya enviado: cuenta como nuevo.
    Instantiator {
        model: servidor.trackedNotifications
        Connections {
            required property var modelData
            target: modelData
            function onSummaryChanged() { raiz.anotar(modelData); }
            function onBodyChanged() { raiz.anotar(modelData); }
        }
    }
}
