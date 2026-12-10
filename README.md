# KAI

Asistente de voz para teléfonos, en Flutter.

## 📥 Descargar KAI

KAI todavía no está en las tiendas. Mientras tanto, se instala el APK desde GitHub.

<p align="center">
  <a href="https://github.com/Paulo1426/KAI/releases/download/apk-latest/kai_v_1.0.0.apk">
    <strong>⬇️ DESCARGAR KAI PARA ANDROID (APK)</strong>
  </a>
</p>

<p align="center">
  <img src="https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=https%3A%2F%2Fgithub.com%2FPaulo1426%2FKAI%2Freleases%2Fdownload%2Fapk-latest%2Fkai_v_1.0.0.apk" alt="Código QR para descargar el APK de KAI" width="220">
  <br>
  <em>Escanea el código QR para descargar el APK</em>
</p>

1. Abre el archivo descargado en tu teléfono Android (7 o más reciente).
2. Si Android lo pide, permite instalar apps desde tu navegador.
3. Si no te deja activar «Mostrar sobre otras apps», entra a la información de la app KAI,
   menú ⋮ y «Permitir ajustes restringidos».

## Ejecutar

Copia `env.example.json` como `env.json` y pulsa F5 en VS Code. Sin datos en `env.json`,
KAI solo contesta el saludo, la hora, la fecha y su nombre.

## Publicar una versión

Con `android/key.properties` y su archivo `.jks` (no van en git; guarda copia de los dos):

```
flutter build apk --release --target-platform android-arm,android-arm64 --dart-define-from-file=env.json
```

El APK se sube como `kai_v_1.0.0.apk` a la versión `apk-latest` de GitHub.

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
