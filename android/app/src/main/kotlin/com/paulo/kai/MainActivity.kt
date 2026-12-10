package com.paulo.kai

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.text.Normalizer

private const val PERMISO_CONTACTOS = 71
private const val PERMISO_ESCUCHA = 72
private const val PERMISO_INICIAL = 73

class MainActivity : FlutterActivity() {
    private var llamada: Pair<String, MethodChannel.Result>? = null
    private var canal: MethodChannel? = null

    // Para cuando la invocación como asistente es la que arranca la app.
    private var invocado = false
    private var activacion: MethodChannel.Result? = null
    private var inicio: MethodChannel.Result? = null
    private var reproductor: MediaPlayer? = null
    private var alAcabar: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        invocado = savedInstanceState == null && esInvocacion(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (esInvocacion(intent)) canal?.invokeMethod("invocado", null)
    }

    override fun onResume() {
        super.onResume()
        EscuchaService.appVisible = true
    }

    override fun onPause() {
        EscuchaService.appVisible = false
        super.onPause()
    }

    override fun onDestroy() {
        EscuchaService.pausadoHasta = 0
        reproductor?.release()
        super.onDestroy()
    }

    private fun esInvocacion(intent: Intent) =
        intent.action == Intent.ACTION_ASSIST &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kai/acciones")
            .also { it.setMethodCallHandler(::atender) }
    }

    private fun atender(orden: MethodCall, result: MethodChannel.Result) {
        when (orden.method) {
            "fue_invocado" -> {
                result.success(invocado)
                invocado = false
                return
            }
            "reproducir" -> return reproducir(orden.argument<String>("ruta")!!, result)
            "callar" -> {
                callar()
                return result.success(null)
            }
            "pedir_permisos" -> return pedirPermisos(result)
            "escucha_activa" -> return result.success(EscuchaService.activo)
            "pausar_escucha" -> {
                EscuchaService.pausadoHasta =
                    if (orden.argument<Boolean>("pausa") == true) SystemClock.elapsedRealtime() + 120_000 else 0
                return result.success(null)
            }
        }
        responder(result) {
            when (orden.method) {
                "alarma" -> alarma(
                    orden.argument<Int>("hora")!!,
                    orden.argument<Int>("minuto")!!,
                    orden.argument<String>("mensaje"),
                )
                "temporizador" -> temporizador(orden.argument<Int>("segundos")!!)
                "abrir_app" -> abrirApp(orden.argument<String>("nombre")!!)
                "mapa" -> mapa(orden.argument<String>("destino")!!)
                "recordatorio" -> recordatorio(
                    orden.argument<String>("titulo")!!,
                    orden.argument<Number>("inicio")!!.toLong(),
                )
                "llamar" -> pedirLlamada(orden.argument<String>("quien")!!, result)
                "ajustes_asistente" -> ajustesAsistente()
                "activar_escucha" -> activarEscucha(result)
                "desactivar_escucha" -> desactivarEscucha()
                else -> "Todavía no sé hacer eso."
            }
        }
    }

    // Devolver null significa que la respuesta llega después (permiso de contactos).
    private fun responder(result: MethodChannel.Result, accion: () -> String?) {
        try {
            accion()?.let { result.success(it) }
        } catch (e: ActivityNotFoundException) {
            result.success("No encontré en tu teléfono una app para hacer eso.")
        } catch (e: Exception) {
            result.error("accion", e.message, null)
        }
    }

    // La respuesta llega al terminar de sonar, o al detenerlo.
    private fun reproducir(ruta: String, result: MethodChannel.Result) {
        callar()
        try {
            reproductor = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build(),
                )
                setDataSource(ruta)
                setOnCompletionListener { callar() }
                setOnErrorListener { _, _, _ ->
                    callar()
                    true
                }
                prepare()
                start()
            }
            alAcabar = result
        } catch (e: Exception) {
            callar()
            result.error("audio", e.message, null)
        }
    }

    private fun callar() {
        reproductor?.release()
        reproductor = null
        alAcabar?.success(null)
        alAcabar = null
    }

    // Android no deja pedir este permiso con un diálogo: se elige en Ajustes.
    private fun ajustesAsistente(): String {
        startActivity(Intent(Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS))
        return "Elige KAI en \"App de asistente digital\"."
    }

    private fun concedido(permiso: String) =
        checkSelfPermission(permiso) == PackageManager.PERMISSION_GRANTED

    private fun pedirPermisos(result: MethodChannel.Result) {
        val faltan = buildList {
            add(Manifest.permission.RECORD_AUDIO)
            add(Manifest.permission.READ_CONTACTS)
            if (Build.VERSION.SDK_INT >= 33) add(Manifest.permission.POST_NOTIFICATIONS)
        }.filterNot(::concedido)
        if (faltan.isEmpty() || inicio != null) return result.success(null)
        inicio = result
        requestPermissions(faltan.toTypedArray(), PERMISO_INICIAL)
    }

    private fun activarEscucha(result: MethodChannel.Result): String? {
        val faltan = buildList {
            if (!concedido(Manifest.permission.RECORD_AUDIO)) add(Manifest.permission.RECORD_AUDIO)
            if (Build.VERSION.SDK_INT >= 33 && !concedido(Manifest.permission.POST_NOTIFICATIONS)) {
                add(Manifest.permission.POST_NOTIFICATIONS)
            }
        }
        if (faltan.isEmpty()) return iniciarEscucha()
        if (activacion != null) return "Primero responde los permisos."
        activacion = result
        requestPermissions(faltan.toTypedArray(), PERMISO_ESCUCHA)
        return null
    }

    private fun iniciarEscucha(): String {
        val servicio = Intent(this, EscuchaService::class.java)
        if (Build.VERSION.SDK_INT >= 26) startForegroundService(servicio) else startService(servicio)
        EscuchaService.activo = true
        if (Settings.canDrawOverlays(this)) return "Listo. Di «oye KAI»."
        startActivity(
            Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")),
        )
        return "Activa «Mostrar sobre otras apps» para que pueda abrirme al oírte."
    }

    private fun desactivarEscucha(): String {
        stopService(Intent(this, EscuchaService::class.java))
        EscuchaService.activo = false
        return "Ya no estoy esperando «oye KAI»."
    }

    private fun alarma(hora: Int, minuto: Int, mensaje: String?): String {
        startActivity(
            Intent(AlarmClock.ACTION_SET_ALARM)
                .putExtra(AlarmClock.EXTRA_HOUR, hora)
                .putExtra(AlarmClock.EXTRA_MINUTES, minuto)
                .putExtra(AlarmClock.EXTRA_MESSAGE, mensaje ?: "KAI")
                .putExtra(AlarmClock.EXTRA_SKIP_UI, true),
        )
        return "Alarma puesta a las %d:%02d.".format(hora, minuto)
    }

    private fun temporizador(segundos: Int): String {
        startActivity(
            Intent(AlarmClock.ACTION_SET_TIMER)
                .putExtra(AlarmClock.EXTRA_LENGTH, segundos)
                .putExtra(AlarmClock.EXTRA_SKIP_UI, true),
        )
        val minutos = segundos / 60
        val resto = segundos % 60
        val duracion = listOfNotNull(
            "$minutos min".takeIf { minutos > 0 },
            "$resto s".takeIf { resto > 0 },
        ).joinToString(" y ")
        return "Temporizador de $duracion en marcha."
    }

    private fun mapa(destino: String): String {
        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=" + Uri.encode(destino))))
        return "Busco $destino en el mapa."
    }

    // shortcut: abre el calendario con el evento listo; avisos propios si se quiere guardar solo.
    private fun recordatorio(titulo: String, inicio: Long): String {
        startActivity(
            Intent(Intent.ACTION_INSERT, CalendarContract.Events.CONTENT_URI)
                .putExtra(CalendarContract.Events.TITLE, titulo)
                .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, inicio),
        )
        return "Revisa el recordatorio y toca guardar."
    }

    private fun simple(texto: String) =
        Normalizer.normalize(texto.lowercase(), Normalizer.Form.NFD)
            .replace(Regex("\\p{Mn}+"), "").trim()

    private fun abrirApp(nombre: String): String {
        val lanzables = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val apps = packageManager.queryIntentActivities(lanzables, 0)
            .map { it.loadLabel(packageManager).toString() to it.activityInfo.packageName }
        val buscado = simple(nombre)
        val app = apps.firstOrNull { simple(it.first) == buscado }
            ?: apps.firstOrNull { simple(it.first).startsWith(buscado) }
            ?: apps.firstOrNull { simple(it.first).contains(buscado) }
        val intent = app?.let { packageManager.getLaunchIntentForPackage(it.second) }
            ?: return "No encontré la app $nombre."
        startActivity(intent)
        return "Abriendo ${app.first}."
    }

    // Se abre el marcador con el número: quien llama es el usuario.
    private fun marcar(numero: String, nombre: String): String {
        startActivity(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", numero, null)))
        return "Toca llamar para comunicarte con $nombre."
    }

    private fun pedirLlamada(quien: String, result: MethodChannel.Result): String? {
        if (quien.matches(Regex("[+*#\\d\\s()-]{3,}"))) return marcar(quien, quien)
        if (checkSelfPermission(Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED) {
            return llamarContacto(quien)
        }
        if (llamada != null) return "Primero responde el permiso de contactos."
        llamada = quien to result
        requestPermissions(arrayOf(Manifest.permission.READ_CONTACTS), PERMISO_CONTACTOS)
        return null
    }

    private fun llamarContacto(quien: String): String {
        val tipo = ContactsContract.CommonDataKinds.Phone.CONTENT_FILTER_URI
        val columnas = arrayOf(
            ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
            ContactsContract.CommonDataKinds.Phone.NUMBER,
        )
        val contactos = linkedMapOf<String, String>()
        contentResolver.query(Uri.withAppendedPath(tipo, Uri.encode(quien)), columnas, null, null, null)
            ?.use { c ->
                while (c.moveToNext()) {
                    contactos.putIfAbsent(c.getString(0) ?: continue, c.getString(1) ?: continue)
                }
            }
        val exactos = contactos.filterKeys { simple(it) == simple(quien) }
        val posibles = exactos.ifEmpty { contactos }
        return when (posibles.size) {
            0 -> "No encontré a $quien en tus contactos."
            1 -> posibles.entries.first().let { marcar(it.value, it.key) }
            else -> "Encontré varios: ${posibles.keys.take(3).joinToString(", ")}. ¿A quién llamo?"
        }
    }

    override fun onRequestPermissionsResult(code: Int, permisos: Array<out String>, resultados: IntArray) {
        super.onRequestPermissionsResult(code, permisos, resultados)
        if (code == PERMISO_INICIAL) {
            inicio?.success(null)
            inicio = null
            return
        }
        if (code == PERMISO_ESCUCHA) {
            val result = activacion ?: return
            activacion = null
            responder(result) {
                if (concedido(Manifest.permission.RECORD_AUDIO)) {
                    iniciarEscucha()
                } else {
                    "Sin permiso de micrófono no puedo esperar «oye KAI»."
                }
            }
            return
        }
        if (code != PERMISO_CONTACTOS) return
        val (quien, result) = llamada ?: return
        llamada = null
        responder(result) {
            if (resultados.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
                llamarContacto(quien)
            } else {
                "Sin permiso de contactos solo puedo marcar números."
            }
        }
    }
}
