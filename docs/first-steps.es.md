# Primeros pasos, para quien nunca ha usado Debian

*[In English](first-steps.md)*

De un equipo sin nada a este escritorio. Cada línea gris es una orden: escríbela y pulsa Intro.

## 1. Instala Debian

Descarga [Debian 13](https://www.debian.org/download) y grábalo en un USB, por ejemplo con [balenaEtcher](https://etcher.balena.io).
**Instalarlo puede borrar lo que haya en el disco: copia antes tus archivos en otro sitio.** En su instalador:

- **Contraseña de root**: déjala vacía, y tu usuario será el administrador. Si pones una, haz también el paso 3.
- **Usar una réplica de red**: sí.
- **Programas a instalar**: desmarca «Entorno de escritorio Debian» y los escritorios de debajo. Deja marcadas las «Utilidades estándar del sistema».

## 2. Entra

Arranca en una pantalla negra con texto. Es normal: el escritorio aún no está. Escribe tu usuario, no `root`, y luego tu contraseña.
**Al escribir una contraseña no se ve nada**, ni siquiera puntos. Se está escribiendo.

Comprueba que hay internet:

    ping -c1 debian.org

Si dice `1 received`, hay.

## 3. Ten sudo

`sudo` ejecuta una orden como administrador. Mira si lo tienes:

    sudo true

Si pide tu contraseña y no dice nada más, pasa al paso 4. Si dice «orden no encontrada» o que no estás en el archivo sudoers, instálalo y date
permiso, con la contraseña de root:

    su - -c "apt install sudo && adduser $USER sudo"
    exit

`exit` cierra la sesión. Vuelve a entrar, para que el permiso cuente, y `sudo true` funcionará.

## 4. Instala lo necesario para descargarlo

En Debian los programas se instalan con `apt`, que ya viene puesto. (`pacman`, `dnf` y otros son de otros sistemas.)

    sudo apt update
    sudo apt install git

Si pregunta si quieres continuar, pulsa Intro.

## 5. Instala el escritorio

    git clone https://github.com/Gitnameb/umbriel-shell ~/shell
    ~/shell/install.sh

No le pongas `sudo` delante: ya pide la contraseña. Antes de empezar dice lo que va a hacer, y descarga cerca de 1 GB.

Si dice «Permiso denegado», dale permiso al archivo para ejecutarse y prueba otra vez:

    chmod +x ~/shell/install.sh
    ~/shell/install.sh

## 6. Reinicia

    sudo reboot

Elige tu usuario y escribe tu contraseña. Después:

- Toca **Super** (la tecla con el logo de Windows) para abrir el menú.
- **Super+Intro** abre una terminal.
- El fondo y lo demás están en los ajustes, el engranaje del menú.

¿Falló algo? Mira [qué hacer](../install/README.md#if-something-does-not-go) (en inglés) o [pregunta](https://github.com/Gitnameb/umbriel-shell/issues).
