# Política de privacidad de KAI

Última actualización: 11 de diciembre de 2026.

KAI es un asistente de voz para Android. Esta página explica qué datos usa, a dónde van y cómo
borrarlos. El código es abierto: <https://github.com/Paulo1426/KAI>.

## Qué datos usa y para qué

| Dato | Para qué | Sale del teléfono |
|---|---|---|
| **Tu voz** | Reconocer lo que dices. La espera de «oye KAI» se hace en el teléfono, sin internet, y el audio no se guarda ni se envía. Al tocar el micrófono, el reconocimiento lo hace el servicio de voz de tu teléfono (normalmente el de Google). | KAI no recibe el audio. |
| **El texto de lo que dices** y los últimos mensajes de la conversación | Responder. Viaja al servidor de KAI y de ahí a Gemini, de Google. El servidor no lo guarda. | Sí |
| **Las respuestas de KAI** (hasta 600 caracteres) | Decirlas con una voz natural, con Gemini. Google no las guarda. Si falla, se dicen con la voz del teléfono. | Sí |
| **Tu cuenta de Google** (correo, nombre y un identificador) | Saber quién eres y poner un límite diario de preguntas por persona. Solo se pide quién eres, nada más de tu cuenta. | Se guarda en el servidor |
| **Contador de uso** (un identificador derivado de tu cuenta y el número de preguntas del día) | Evitar abusos. Solo se guarda el día en curso; los anteriores se borran solos. | Se guarda en el servidor |
| **Contactos** | Buscar el número de «Ana» cuando dices «llama a Ana». Se lee en el teléfono; los nombres y números no se envían. | No |
| **Calendario** | Decirte qué tienes agendado. Se lee en el teléfono; los títulos no se envían. | No |
| **Micrófono en segundo plano** | Solo si activas «Esperar oye KAI»; se avisa con una notificación fija. | No |

KAI no usa publicidad, no vende datos y no rastrea tu ubicación.

## Con quién se comparte

- **Google (Gemini)**: recibe el texto de tus preguntas y las respuestas para generar la voz.
  Si el servicio usa el plan gratuito de la API, Google puede usar ese contenido para mejorar
  sus productos, según sus condiciones. Evita decir datos sensibles a KAI.
- **Supabase**: aloja el servidor, tu cuenta y el contador de uso.
- **Open-Meteo**: recibe el nombre de la ciudad cuando preguntas por el clima.

## Cuánto tiempo se guardan

La cuenta se guarda mientras la uses. El contador de uso, solo el día en curso. Lo que dices no se guarda en el servidor.

## Cómo borrar tus datos

- **Desde la app:** abre el icono de cuenta y pulsa **Borrar mi cuenta**. Se borra tu cuenta del
  servidor y KAI deja de tener acceso a tu cuenta de Google. Si solo quieres cerrar sesión, pulsa
  **Desconectar**.
- **Sin la app:** abre un aviso en <https://github.com/Paulo1426/KAI/issues> con el título «Borrar mi
  cuenta» y el correo de tu cuenta de Google.

Si desinstalas la app, se borran los datos del teléfono.

## Menores

KAI no está dirigido a menores de 13 años.

## Cambios

Si esta política cambia, se actualiza aquí con una nueva fecha.
