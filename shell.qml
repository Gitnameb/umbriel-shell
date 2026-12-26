//@ pragma UseQApplication
//@ pragma IconTheme breeze-dark
// Shell básica para Umbriel. Cada pieza vive en su archivo; aquí solo se juntan.
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        Fondo {}
    }
    Variants {
        model: Quickshell.screens
        Barra { onAbrirLanzador: lanzador.alternar() }
    }
    Lanzador { id: lanzador }
    Notificaciones {}

    // qs -p ~/umbriel-shell ipc call lanzador alternar
    IpcHandler {
        target: "lanzador"
        function alternar(): void { lanzador.alternar(); }
    }
}
