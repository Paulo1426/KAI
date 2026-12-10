# KAI

Asistente de voz para teléfonos, en Flutter.

## Ejecutar

Copia `env.example.json` como `env.json` y pulsa F5 en VS Code. Sin datos en `env.json`,
KAI solo contesta el saludo, la hora, la fecha y su nombre.

## Servidor (Supabase)

1. Crea un proyecto y activa Authentication > Sign In / Providers > Anonymous sign-ins.
2. En Edge Functions > Secrets agrega `GEMINI_API_KEY`.
3. Publica la base de datos y la función:

   ```
   npx supabase login
   npx supabase link --project-ref TU_REF
   npx supabase db push
   npx supabase functions deploy preguntar hablar
   ```

4. Pon en `env.json` la URL del proyecto y la clave *publishable* (nunca la *secret*).

## Palabra de activación

Con el interruptor "Esperar «oye KAI»", el teléfono la reconoce sin conexión con
[Vosk](https://alphacephei.com/vosk/) y su modelo pequeño en español (Apache 2.0).
La primera compilación descarga el modelo (39 MB).

## Voces

Una masculina y una femenina de Gemini, generadas por la función `hablar` con su
propio límite diario. Sin conexión habla la voz del teléfono. Modelo por defecto:
`gemini-3.8-flash-lite-tts` (se cambia con el secreto `GEMINI_TTS_MODEL`).
