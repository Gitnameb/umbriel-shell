# Vincular Google Calendar

[In English](google-calendar.md)

Con esto, el calendario de la shell muestra tus eventos y cumpleaños, te avisa y deja crear, editar y borrar eventos, que también cambian en tu teléfono.
Se tarda unos 15 minutos, es gratis y no hace falta tarjeta.

## Qué vas a hacer, y por qué

Google no deja que cualquier programa lea un calendario. Pide dos cosas:

- **Una llave**, que dice qué programa llama a la puerta. La shell no trae ninguna: cada persona crea la suya en Google Cloud, la web de Google para
  quien hace programas. Por eso verás palabras como «proyecto» o «desarrollador»: para Google, quien desarrolla la app eres tú.
- **Un permiso**, que das al iniciar sesión en el navegador. La shell nunca ve tu contraseña: Google le entrega un pase que solo sirve para el calendario.

La llave se crea una vez. Los nombres de los botones pueden cambiar un poco, porque Google retoca su web a menudo.

## Antes de empezar

- Usa la **misma cuenta** que tu calendario del teléfono, en todos los pasos. Si tienes varias en el navegador, mira cuál está arriba a la derecha.
- Activa la **verificación en 2 pasos** en <https://myaccount.google.com/signinoptions/twosv>. Sin ella, Google Cloud no deja entrar. Tarda unos minutos
  en surtir efecto.
- Google Cloud ofrece una prueba gratuita con crédito de 300 $. **Ignórala**: es para servicios de pago.

## Crear la llave

En la shell: pulsa el reloj → **Vincular Google Calendar**. Los pasos de esa página abren las mismas direcciones que estos. Arriba, junto al logo de
Google Cloud, sale el proyecto elegido: desde el paso 2 tiene que ser siempre el tuyo.

### 1. Crear un proyecto

<https://console.cloud.google.com/projectcreate>

Es la carpeta donde queda guardado lo demás. Pon cualquier nombre, por ejemplo `Shell Calendar`, y pulsa **Crear**.

### 2. Activar el calendario

<https://console.cloud.google.com/apis/library/calendar-json.googleapis.com>

Pulsa **Habilitar**. Así tu proyecto puede hablar con Google Calendar.

### 3. Rellenar la aplicación

<https://console.cloud.google.com/auth/overview>

Pulsa **Comenzar** y rellena:

1. **Información de la app**: un nombre y tu correo.
2. **Público**: **Usuarios externos**. «Interno» es solo para organizaciones. Que diga «externos» no da acceso a nadie a tu calendario.
3. **Información de contacto**: tu correo.
4. **Finalizar**: acepta la política y pulsa **Crear**.

### 4. Agregarte como usuario de prueba

<https://console.cloud.google.com/auth/audience>

La app empieza «en prueba» y solo entra quien esté en su lista: haberla creado no basta.

1. En **Usuarios de prueba**, pulsa **Agregar usuarios**.
2. Escribe tu correo, pulsa Intro y después **Guardar**.
3. Comprueba que tu correo sale en la tabla y que pone **1 usuario**.

### 5. Crear la llave

<https://console.cloud.google.com/auth/clients>

1. Pulsa **Crear cliente**.
2. En el tipo, elige **App de escritorio**. Los demás tipos no sirven.
3. Pulsa **Crear** y, en la ventana que sale, **Descargar JSON**. Hazlo en ese momento: puede que después no te deje.

Se descarga un archivo que empieza por `client_secret`. No lo compartas ni lo pegues en ningún sitio.

## Vincular

1. En la shell: reloj → **Vincular Google Calendar** → **Vincular**. La shell mueve la llave de tus descargas a una carpeta privada y abre el navegador.
2. Elige tu cuenta.
3. Google dirá que **no verificó esta app**. Es normal, porque es la tuya. Pulsa **Continuar**; si no lo ves, está en
   **Configuración avanzada**, como **Ir a Shell Calendar (no es seguro)**.
4. Marca **las dos casillas** y continúa: ver y editar los eventos, y ver la lista de tus calendarios. La shell no pide nada más.
5. Cuando la página diga que ya puedes cerrarla, abre el reloj: tus eventos están ahí.

Qué calendarios se ven y si hay avisos se elige en Ajustes → Google Calendar.

## Que no caduque cada 7 días

Mientras la app está en prueba, Google retira el permiso a los 7 días. La shell avisa y conserva los últimos eventos: pulsa **Volver a vincular** y repite
solo la parte de «Vincular». La llave sigue valiendo.

Para no repetirlo hay que publicar la app, y Google exige que tenga una página de inicio y una política de privacidad públicas, aunque la app sea solo para
ti. Ya están escritas: se copian con un fork, gratis, y sirven sin cambiar nada. Solo se verá tu usuario de GitHub.

1. En <https://github.com/Gitnameb/shell-calendar>, pulsa **Fork**.
2. En tu copia: **Settings** → **Pages** → **Deploy from a branch** → `main`, `/ (root)` → **Save**. En unos minutos se abre
   `https://TU-USUARIO.github.io/shell-calendar/`.
3. En <https://console.cloud.google.com/auth/branding>, con tu proyecto elegido, rellena y pulsa **Guardar**:
   - Nombre de la aplicación: `Shell Calendar`, como en las páginas.
   - Página principal: `https://TU-USUARIO.github.io/shell-calendar/`
   - Política de privacidad: `https://TU-USUARIO.github.io/shell-calendar/privacy.html`
   - Dominios autorizados: `TU-USUARIO.github.io`, sin `https://`.
   - Contacto del desarrollador: tu correo.
   - El logotipo y las condiciones del servicio, vacíos. Un logotipo obligaría a pasar una verificación.
4. En <https://console.cloud.google.com/auth/audience>, pulsa **Publicar la app** y confirma. Tiene que poner **En producción**.
5. En la shell, **Desvincular** y **Vincular** otra vez: el permiso anterior seguiría caducando.

Google dice que la app «estará disponible para cualquier usuario». Nadie ve por eso tu calendario: cada persona solo puede dar permiso sobre su propia cuenta,
y haría falta tu llave. Tampoco hay que enviarla a verificar: [las de uso personal están exentas](https://support.google.com/cloud/answer/13464323). A cambio,
al vincular sigue saliendo el aviso de que Google no la verificó; comprueba que el correo que nombra es el tuyo.

El permiso también se pierde si pasa 6 meses sin usarse o si lo retiras desde tu cuenta.

## Si algo falla

| Qué sale | Qué hacer |
| --- | --- |
| «Se bloqueó el acceso a Google Cloud» | Activa la verificación en 2 pasos, espera unos minutos y recarga. |
| «Error 403: access_denied», la app «no completó el proceso de verificación» | Tu correo no está en los usuarios de prueba: paso 4. |
| «Para publicar tu app, debes completar la configuración» | Faltan las páginas: «Que no caduque cada 7 días». Para probar, basta con el paso 4. |
| «Falta el dominio…» | Agrégalo en **Dominios autorizados**, en la misma página. |
| La llave no está en tus descargas | Descárgala otra vez en el paso 5, con el nombre que trae, en tu carpeta de descargas. |
| Esa llave no sirve | No es del tipo App de escritorio. Pulsa **Usar otra llave** y repite el paso 5. |
| Falta un permiso | Vincula otra vez y marca las dos casillas. |
| El calendario aún no está activado | Haz el paso 2 en el mismo proyecto y espera unos minutos. |
| Un evento nuevo del teléfono no sale | Se actualiza cada 15 minutos. Para no esperar: Ajustes → Google Calendar → **Actualizar ahora**. |

## Qué puede tener un evento

Título, inicio y fin, días enteros, repeticiones, avisos (hasta 5, como aviso o por correo), lugar, descripción, color, calendario, ocupado o disponible, privacidad,
zona horaria y Google Meet. Un cumpleaños solo tiene nombre, fecha, color y avisos: Google no permite más.

- Con **Empieza** o **Termina** elegido, pulsa el día en el mes.
- Al cambiar o borrar algo que se repite, pregunta qué días: solo ese, ese y los siguientes, o todos. Con «Este día y los siguientes», los días que se cambiaron uno a uno vuelven a
  ser como los demás.
- Los invitados, los archivos adjuntos y las tareas se cambian en Google. Lo que un evento ya tenga allí se conserva.

## Dónde queda todo, y cómo quitarlo

La llave, el permiso y una copia de los eventos están en `~/.local/share/umbriel-edit/calendar`, que solo puede leer tu usuario. La shell habla
directamente con Google, sin nadie en medio.

**Desvincular**, en Ajustes → Google Calendar, devuelve el permiso y borra la copia; tus eventos siguen en tu cuenta. También puedes retirarlo desde
<https://myaccount.google.com/connections>. Para borrar además la llave, desvincula, pulsa **Usar otra llave** y elimina el proyecto en Google Cloud.
