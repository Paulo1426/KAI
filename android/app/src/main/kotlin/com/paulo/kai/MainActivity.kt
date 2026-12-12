package com.paulo.kai

import android.Manifest
import android.app.SearchManager
import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.MediaStore
import android.provider.Settings
import android.telephony.PhoneNumberUtils
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.text.Normalizer
import java.time.LocalDate
import org.json.JSONArray
import org.json.JSONObject

private const val PERMISO_CONTACTOS = 71
private const val PERMISO_ESCUCHA = 72
private const val PERMISO_INICIAL = 73
private const val PERMISO_CALENDARIO = 74
private const val WHATSAPP = "com.whatsapp"
private const val FILA_WHATSAPP = "vnd.android.cursor.item/vnd.com.whatsapp."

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
                    orden.argument<Number>("fin")!!.toLong(),
                )
                "agenda" -> agenda(orden.argument<Int>("anio")!!, orden.argument<Int>("mes")!!, orden.argument<Int>("dia")!!)
                "llamar" -> pedirLlamada(orden.argument<String>("quien")!!, result)
                "youtube" -> youtube(orden.argument<String>("busqueda")!!)
                "musica" -> musica(orden.argument<String>("consulta")!!)
                "whatsapp" -> whatsapp(
                    orden.argument<String>("quien")!!,
                    orden.argument<String>("tipo")!!,
                    orden.argument<String>("texto"),
                )
                "controlar" -> controlar(orden.argument<String>("accion")!!)
                "sms" -> sms(orden.argument<String>("quien")!!, orden.argument<String>("texto"))
                "linterna" -> linterna(orden.argument<String>("estado")!!)
                "ajustes" -> ajustes(orden.argument<String>("cual")!!)
                "bateria" -> bateria()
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
            add(Manifest.permission.READ_CALENDAR)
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
    private fun recordatorio(titulo: String, inicio: Long, fin: Long): String {
        startActivity(
            Intent(Intent.ACTION_INSERT, CalendarContract.Events.CONTENT_URI)
                .putExtra(CalendarContract.Events.TITLE, titulo)
                .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, inicio)
                .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, fin),
        )
        return "Revisa el evento y toca guardar."
    }

    // Los eventos de un día de todos los calendarios del teléfono (también el de Google).
    private fun agenda(anio: Int, mes: Int, dia: Int): String {
        if (!concedido(Manifest.permission.READ_CALENDAR)) {
            requestPermissions(arrayOf(Manifest.permission.READ_CALENDAR), PERMISO_CALENDARIO)
            return JSONObject().put("error", "Acepta el permiso del calendario y vuelve a preguntarme.").toString()
        }
        // Por día juliano, para que los eventos de todo el día caigan en su día.
        val juliano = LocalDate.of(anio, mes, dia).toEpochDay() + 2_440_588L
        val uri = CalendarContract.Instances.CONTENT_BY_DAY_URI.buildUpon()
            .also { ContentUris.appendId(it, juliano); ContentUris.appendId(it, juliano) }.build()
        val items = JSONArray()
        contentResolver.query(
            uri,
            arrayOf(CalendarContract.Instances.TITLE, CalendarContract.Instances.BEGIN, CalendarContract.Instances.ALL_DAY),
            null, null, "${CalendarContract.Instances.BEGIN} ASC",
        )?.use { c ->
            while (c.moveToNext() && items.length() < 10) {
                items.put(
                    JSONObject().put("titulo", c.getString(0)).put("inicio", c.getLong(1))
                        .put("todo_el_dia", c.getInt(2) == 1),
                )
            }
        }
        return JSONObject().put("items", items).toString()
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

    // shortcut: abre los resultados; reproducir el primero pide una clave de la API de YouTube.
    private fun youtube(busqueda: String): String {
        val url = "https://www.youtube.com/results?search_query=" + Uri.encode(busqueda)
        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        return "Busco $busqueda en YouTube."
    }

    private fun musica(consulta: String): String {
        try {
            startActivity(
                Intent(MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH)
                    .putExtra(MediaStore.EXTRA_MEDIA_FOCUS, "vnd.android.cursor.item/*")
                    .putExtra(SearchManager.QUERY, consulta),
            )
        } catch (e: ActivityNotFoundException) {
            return youtube(consulta) // sin app de música, se busca en YouTube
        }
        return "Pongo $consulta."
    }

    // Mensajes: enlace oficial wa.me con el número del contacto. Llamadas: la fila de WhatsApp del
    // contacto en la agenda; si no está, se abre el chat.
    private fun whatsapp(quien: String, tipo: String, texto: String?): String {
        val (contacto, frase) = contactoUnico(quien, "¿A quién busco?")
        if (contacto == null) return frase!!
        val (nombre, telefono) = contacto.key to contacto.value
        if (tipo != "mensaje") {
            filaWhatsapp(nombre, if (tipo == "llamada") "voip.call" else "video.call")?.let { fila ->
                startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(fila.first, fila.second).setPackage(WHATSAPP))
                return if (tipo == "llamada") "Llamando a $nombre por WhatsApp." else "Videollamada a $nombre por WhatsApp."
            }
        }
        // shortcut: un número sin código de país se completa con el del idioma del teléfono.
        val pais = resources.configuration.locales[0].country
        val digitos = (PhoneNumberUtils.formatNumberToE164(telefono, pais) ?: telefono).filter(Char::isDigit)
        val enlace = "https://wa.me/$digitos" + (texto?.let { "?text=" + Uri.encode(it) } ?: "")
        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(enlace)).setPackage(WHATSAPP))
        return when {
            tipo != "mensaje" -> "Abrí el chat con $nombre; toca el teléfono para llamar."
            texto != null -> "Mensaje para $nombre listo; toca enviar."
            else -> "Abro el chat con $nombre."
        }
    }

    // La fila que WhatsApp pone en la agenda: abrirla inicia la llamada. Devuelve su dirección y tipo.
    private fun filaWhatsapp(nombre: String, clase: String): Pair<Uri, String>? {
        val tipo = FILA_WHATSAPP + clase
        contentResolver.query(
            ContactsContract.Data.CONTENT_URI,
            arrayOf(ContactsContract.Data._ID),
            "${ContactsContract.Data.MIMETYPE} = ? AND ${ContactsContract.Data.DISPLAY_NAME} = ?",
            arrayOf(tipo, nombre), null,
        )?.use { c ->
            if (c.moveToFirst()) {
                return ContentUris.withAppendedId(ContactsContract.Data.CONTENT_URI, c.getLong(0)) to tipo
            }
        }
        return null
    }

    // Deja el SMS escrito: quien lo envía es el usuario.
    private fun sms(quien: String, texto: String?): String {
        val (contacto, frase) = contactoUnico(quien, "¿A quién escribo?")
        if (contacto == null) return frase!!
        startActivity(
            Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:" + Uri.encode(contacto.value)))
                .putExtra("sms_body", texto ?: ""),
        )
        return if (texto != null) "Mensaje para ${contacto.key} listo; toca enviar." else "Abro el mensaje para ${contacto.key}."
    }

    // No pide permiso de cámara: encender el flash no usa la cámara.
    private fun linterna(estado: String): String {
        val camaras = getSystemService(CameraManager::class.java)
        val id = camaras.cameraIdList.firstOrNull {
            camaras.getCameraCharacteristics(it).get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
        } ?: return "Este teléfono no tiene linterna."
        camaras.setTorchMode(id, estado == "encender")
        return if (estado == "encender") "Linterna encendida." else "Linterna apagada."
    }

    // Android no deja activar estos ajustes desde una app: se abre su pantalla.
    private fun ajustes(cual: String): String {
        val (accion, nombre) = when (cual) {
            "wifi" -> Settings.ACTION_WIFI_SETTINGS to "Wi-Fi"
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS to "Bluetooth"
            "pantalla" -> Settings.ACTION_DISPLAY_SETTINGS to "pantalla y brillo"
            "sonido" -> Settings.ACTION_SOUND_SETTINGS to "sonido"
            "bateria" -> Settings.ACTION_BATTERY_SAVER_SETTINGS to "batería"
            "ubicacion" -> Settings.ACTION_LOCATION_SOURCE_SETTINGS to "ubicación"
            "redes" -> Settings.ACTION_WIRELESS_SETTINGS to "redes"
            else -> Settings.ACTION_APPLICATION_SETTINGS to "aplicaciones"
        }
        startActivity(Intent(accion))
        return "Abro los ajustes de $nombre."
    }

    private fun bateria(): String {
        val bateria = getSystemService(BatteryManager::class.java)
        val nivel = bateria.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        return "Tienes $nivel por ciento de batería" + if (bateria.isCharging) " y está cargando." else "."
    }

    private fun controlar(accion: String): String {
        val audio = getSystemService(AudioManager::class.java)
        val tecla = mapOf(
            "pausa" to KeyEvent.KEYCODE_MEDIA_PAUSE,
            "seguir" to KeyEvent.KEYCODE_MEDIA_PLAY,
            "siguiente" to KeyEvent.KEYCODE_MEDIA_NEXT,
            "anterior" to KeyEvent.KEYCODE_MEDIA_PREVIOUS,
        )[accion]
        if (tecla != null) {
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, tecla))
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, tecla))
        } else {
            val sentido = if (accion == "subir_volumen") AudioManager.ADJUST_RAISE else AudioManager.ADJUST_LOWER
            audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, sentido, AudioManager.FLAG_SHOW_UI)
        }
        return "Listo."
    }

    // Se abre el marcador con el número: quien llama es el usuario.
    private fun marcar(numero: String, nombre: String): String {
        startActivity(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", numero, null)))
        return "Toca llamar para comunicarte con $nombre."
    }

    private fun pedirLlamada(quien: String, result: MethodChannel.Result): String? {
        if (quien.matches(Regex("[+\\d\\s()-]{3,}"))) return marcar(quien, quien)
        if (checkSelfPermission(Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED) {
            return llamarContacto(quien)
        }
        if (llamada != null) return "Primero responde el permiso de contactos."
        llamada = quien to result
        requestPermissions(arrayOf(Manifest.permission.READ_CONTACTS), PERMISO_CONTACTOS)
        return null
    }

    // Contactos (nombre y número) que coinciden con [quien]; si alguno coincide exacto, solo esos.
    private fun contactos(quien: String): Map<String, String> {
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
        return contactos.filterKeys { simple(it) == simple(quien) }.ifEmpty { contactos }
    }

    // El único contacto que coincide con [quien], o la frase que explica por qué no hay uno.
    private fun contactoUnico(quien: String, pregunta: String): Pair<Map.Entry<String, String>?, String?> {
        if (!concedido(Manifest.permission.READ_CONTACTS)) return null to "Necesito el permiso de contactos para eso."
        val posibles = contactos(quien)
        return when (posibles.size) {
            0 -> null to "No encontré a $quien en tus contactos."
            1 -> posibles.entries.first() to null
            else -> null to "Encontré varios: ${posibles.keys.take(3).joinToString(", ")}. $pregunta"
        }
    }

    private fun llamarContacto(quien: String): String {
        val (contacto, frase) = contactoUnico(quien, "¿A quién llamo?")
        return contacto?.let { marcar(it.value, it.key) } ?: frase!!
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
