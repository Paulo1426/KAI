# Publicar KAI en Play Store

Todo lo que hay que pegar o subir en Play Console. Las imágenes están en `docs/play/`. Los textos de las respuestas están
escritos con lo que hace el código hoy; revísalos antes de enviarlos.

## Archivos

| Qué | Dónde |
|---|---|
| App Bundle | `build/app/outputs/bundle/release/app-release.aab` (se genera, no está en git) |
| Icono 512×512 | `docs/play/icono-512.png` |
| Política de privacidad | <https://paulo1426.github.io/KAI/privacidad.html> |
| Página principal | <https://paulo1426.github.io/KAI/> (rama `gh-pages`; si cambia `PRIVACIDAD.md`, actualiza allí `privacidad.html`) |
| Capturas del teléfono | `docs/play/captura-1-inicio.png`, `captura-2-escuchando.png`, `captura-3-oye.png` y `captura-4-bienvenida.png` (1080×1920) |
| Gráfico de función | `docs/play/grafico-1024x500.png` (1024×500) |

## Ficha de la tienda

- **Nombre:** KAI
- **Categoría:** Herramientas (o Productividad)
- **Descripción breve (80):** Asistente de voz en español: alarmas, llamadas, música, WhatsApp y calendario. (78)

**Descripción completa**

> KAI es un asistente de voz en español para tu teléfono. Toca el micrófono y pídele cosas con tus
> palabras, o di «oye KAI» con la app cerrada.
>
> Con KAI puedes:
> • Poner alarmas y temporizadores.
> • Llamar a un contacto por su nombre o por WhatsApp, y dejar listo un mensaje de WhatsApp o un SMS.
> • Buscar música o videos, y pausar, seguir, cambiar de canción o subir y bajar el volumen.
> • Abrir apps, buscar lugares en el mapa y abrir los ajustes del teléfono.
> • Encender la linterna y decirte la batería.
> • Decirte qué tienes agendado y preparar un evento en tu calendario.
> • Consultar el clima, la hora y la fecha.
>
> Dos voces a elegir, una masculina y una femenina.
>
> Tú tienes siempre la última palabra: para llamar, escribir o guardar un evento, KAI deja todo listo y
> tú tocas el botón. Tus contactos y tu calendario se quedan en el teléfono.
>
> Para conversar necesitas iniciar sesión con tu cuenta de Google. Solo se usa para saber quién eres
> y poner un límite diario de preguntas por persona. Puedes borrar tu cuenta desde la app.

## Acceso a la app (Contenido de la app → datos de inicio de sesión)

Para conversar hay que iniciar sesión, así que Play pide una cuenta para revisar. Crea un Gmail **solo para
eso**, sin verificación en dos pasos, y escribe su correo y contraseña en Play Console (nunca en el
repositorio). Instrucciones para pegar, en inglés:

> 1. Open the app and tap "Continuar" on the welcome screen. 2. Tap the account icon at the top and choose
> "Conectar con Google". 3. Sign in with the account provided. 4. Tap the microphone and ask a question in
> Spanish, for example "¿Qué puedes hacer?".

[Requisitos de Google](https://support.google.com/googleplay/android-developer/answer/15748846).

## Permisos: qué responder si Play pregunta

| Permiso | Para qué se usa | Sin él |
|---|---|---|
| `RECORD_AUDIO` | Escucharte al tocar el micrófono y esperar «oye KAI». | No hay voz. |
| `READ_CONTACTS` | Buscar el número de «Ana» al decir «llama a Ana». No se envía fuera. | Solo marca números dichos. |
| `READ_CALENDAR` | Decirte qué tienes agendado. No se envía fuera. | Pide el permiso al preguntar. |
| `POST_NOTIFICATIONS` | Aviso fijo mientras espera «oye KAI». | Sin aviso, el servicio no puede mostrarse. |
| `FOREGROUND_SERVICE` + `_MICROPHONE` | Esperar «oye KAI» con la app cerrada (opcional, el usuario lo enciende). | Funciona al tocar el micrófono. |
| `SYSTEM_ALERT_WINDOW` | Abrir KAI al oír «oye KAI» desde segundo plano. Se pide al activar esa función y se envía a la pantalla del sistema. | Muestra una notificación «Toca para hablar». |
| `SET_ALARM` | Poner alarmas y temporizadores. | — |
| `INTERNET` | Hablar con el servidor de KAI. | — |

KAI **no** usa el servicio de accesibilidad.

### Servicio en primer plano (micrófono)

- **Tipo:** micrófono. **Uso:** «Background Audio Access» (comandos de voz).
- **Qué hace:** si el usuario activa «Esperar “oye KAI”», un servicio con notificación fija detecta la
  frase en el teléfono, sin enviar audio. El usuario lo apaga con el mismo interruptor o desde la
  notificación.
- **Video** (hay que subirlo a YouTube como «no listado» y pegar el enlace): 1) abrir KAI, 2) activar
  «Esperar “oye KAI”», aceptar permisos, 3) enseñar la notificación fija, 4) decir «oye KAI» con la
  pantalla apagada y ver que se abre, 5) apagar el interruptor y ver desaparecer la notificación.

## Seguridad de los datos (borrador)

¿La app recoge o comparte datos? **Sí.** Cifrado en tránsito: **sí** (HTTPS). Los usuarios pueden
pedir que se borren sus datos: **sí**. Dirección para borrar la cuenta:
<https://paulo1426.github.io/KAI/borrar-cuenta.html> (también hay botón en la app).

| Tipo de dato | Recogido | Compartido | Para qué |
|---|---|---|---|
| Correo y nombre (información personal) | Sí | No | Cuenta y funcionamiento de la app |
| ID de usuario | Sí | No | Cuenta, límite diario de uso |
| Mensajes (el texto de lo que dices) | Sí, solo se procesa | **Sí, con Google (Gemini)** | Responder |
| Audio | No (la voz se reconoce en el teléfono) | — | — |
| Contactos y calendario | No (se leen y se quedan en el teléfono) | — | — |

Marca los datos de «Mensajes» como **compartidos** mientras la llave de Gemini sea del plan gratuito:
Google puede usarlos para mejorar sus productos. Con un plan de pago deja de ser así y puedes
cambiar la respuesta.

## Antes de enviar a producción

1. **Google Cloud:** quitar `calendar.events` de *Acceso a los datos*. En *Branding* poner el nombre, los
   correos, la página principal y la política de arriba, el dominio autorizado `paulo1426.github.io` y
   ningún logo. Luego *Público* → **Publicar la app**, o solo entran los usuarios de prueba. Mostrar nombre
   y logo en la pantalla de Google pide una
   [verificación de marca](https://developers.google.com/identity/protocols/oauth2/production-readiness/brand-verification),
   que puede hacerse después.
2. **Firma de Play (sin esto no se puede iniciar sesión en la app bajada de Play):** Play vuelve a firmar
   la app con su propia clave. Tras subir el primer `.aab`, copia la huella SHA-1 de *Integridad de la
   app → Firma de aplicaciones* y crea en Google Cloud otro cliente **Android** con `com.paulo.kai` y esa
   huella.
3. **Gemini:** facturación activada, topes del servidor subidos (`POR_USUARIO_AL_DIA` y `TOTAL_AL_DIA`
   en `supabase/functions/*/index.ts`) y alerta de gasto.
4. **Prueba cerrada:** una cuenta de desarrollador *personal* creada después del 13 de noviembre de 2023
   debe tener una prueba cerrada con **12 testers, 14 días seguidos**, antes de pedir producción
   ([Google](https://support.google.com/googleplay/android-developer/answer/14151465)). Sube el `.aab` a
   «Prueba cerrada», añade a los testers por correo (hay que pasarlos también a Google Cloud si la app
   sigue en *Pruebas*) y consigue unos cuantos más de 12 por si alguno se sale.
5. **Respaldo** de `kai-release.jks`, `key.properties` y `build/symbols/<versión>`. Al subir el primer
   `.aab`, Play te ofrece su firma de aplicaciones: acéptala; tu `.jks` pasa a ser la clave de subida.
6. **Cada versión nueva:** subir `version` en `pubspec.yaml` (1.0.1+2 → +3…) y compilar de nuevo.
