package com.paulo.kai

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Build
import android.os.IBinder
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import org.vosk.Model
import org.vosk.Recognizer
import org.vosk.android.StorageService

private const val ETIQUETA = "KaiEscucha"
private const val CANAL = "escucha"
private const val APAGAR = "com.paulo.kai.APAGAR"
private const val FRECUENCIA = 16000

// Palabras que compiten con la frase: sin ellas casi cualquier cosa suena a "oye kai".
private const val SENUELOS = "kai oye oiga hoy hay que qué acá aquí ahí ay calor calle casa " +
    "cada casi caso cama cara como con a y o el la de en no si un ya va voy hola bueno " +
    "juan ven ir me te se lo es por para"

/**
 * Espera "oye KAI" sin conexión y sin guardar audio. Al oírlo suelta el micrófono
 * y abre la app como si la invocaran de asistente.
 */
class EscuchaService : Service() {
    companion object {
        @Volatile var activo = false

        // Mientras la app escucha o habla no se usa el micrófono (hora de elapsedRealtime).
        @Volatile var pausadoHasta = 0L

        @Volatile var appVisible = false
    }

    private var hilo: Thread? = null

    @Volatile private var seguir = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == APAGAR || intent == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        activo = true
        pausadoHasta = 0
        mostrarAviso()
        if (!seguir) {
            seguir = true
            StorageService.unpack(
                this, "vosk-model-small-es-0.42", "modelo",
                { modelo -> if (seguir) hilo = Thread { escuchar(modelo) }.also { it.start() } else modelo.close() },
                { e -> Log.e(ETIQUETA, "No se pudo preparar el modelo", e); stopSelf() },
            )
        }
        // shortcut: no revive tras reiniciar el teléfono; Android no deja abrir el micrófono así.
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        activo = false
        seguir = false
        hilo?.join(1000)
        hilo = null
        super.onDestroy()
    }

    private fun escuchar(modelo: Model) {
        val gramatica = JSONArray(listOf("oye kai") + SENUELOS.split(" ") + "[unk]").toString()
        val reconocedor = Recognizer(modelo, FRECUENCIA.toFloat(), gramatica).apply { setWords(true) }
        val bloque = ShortArray(FRECUENCIA / 10)
        var microfono: AudioRecord? = null
        try {
            while (seguir) {
                if (SystemClock.elapsedRealtime() < pausadoHasta) {
                    microfono?.release()
                    microfono = null
                    Thread.sleep(150)
                    continue
                }
                val mic = microfono ?: abrirMicrofono().also {
                    microfono = it
                    reconocedor.reset()
                }
                val leidas = mic.read(bloque, 0, bloque.size)
                if (leidas <= 0) {
                    mic.release()
                    microfono = null
                    Thread.sleep(1000)
                } else if (reconocedor.acceptWaveForm(bloque, leidas) && esLaFrase(reconocedor.result)) {
                    // Margen para que la app tome el micrófono; si no lo hace, se reanuda solo.
                    pausadoHasta = SystemClock.elapsedRealtime() + 10_000
                    microfono?.release()
                    microfono = null
                    despertar()
                }
            }
        } catch (e: Exception) {
            Log.e(ETIQUETA, "Se detuvo la escucha", e)
            stopSelf()
        } finally {
            microfono?.release()
            reconocedor.close()
            modelo.close()
        }
    }

    // El permiso se comprueba antes de arrancar el servicio.
    @Suppress("MissingPermission")
    private fun abrirMicrofono(): AudioRecord {
        val minimo = AudioRecord.getMinBufferSize(
            FRECUENCIA, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT,
        )
        return AudioRecord(
            MediaRecorder.AudioSource.VOICE_RECOGNITION, FRECUENCIA,
            AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT,
            maxOf(minimo, FRECUENCIA),
        ).also {
            check(it.state == AudioRecord.STATE_INITIALIZED) { "micrófono no disponible" }
            it.startRecording()
        }
    }

    // La frase debe abrir lo dicho y reconocerse con seguridad.
    private fun esLaFrase(resultado: String): Boolean {
        val palabras = JSONObject(resultado).optJSONArray("result") ?: return false
        if (palabras.length() < 2) return false
        return listOf("oye", "kai").withIndex().all { (i, esperada) ->
            val palabra = palabras.getJSONObject(i)
            palabra.getString("word") == esperada && palabra.getDouble("conf") >= 0.7
        }
    }

    private fun despertar() {
        val abrir = Intent(this, MainActivity::class.java)
            .setAction(Intent.ACTION_ASSIST)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        // Desde segundo plano Android solo deja abrirse con "Mostrar sobre otras apps".
        if (appVisible || Settings.canDrawOverlays(this)) {
            startActivity(abrir)
        } else {
            gestor().notify(2, aviso("Te escuché", "Toca para hablar", abrir).setAutoCancel(true).build())
        }
    }

    private fun gestor() = getSystemService(NotificationManager::class.java)

    private fun aviso(titulo: String, texto: String, alTocar: Intent): Notification.Builder {
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            gestor().createNotificationChannel(
                NotificationChannel(CANAL, "Escucha de KAI", NotificationManager.IMPORTANCE_DEFAULT)
                    .apply { setSound(null, null) },
            )
            Notification.Builder(this, CANAL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle(titulo)
            .setContentText(texto)
            .setContentIntent(
                PendingIntent.getActivity(this, 0, alTocar, PendingIntent.FLAG_IMMUTABLE),
            )
    }

    private fun mostrarAviso() {
        val apagar = PendingIntent.getService(
            this, 1, Intent(this, EscuchaService::class.java).setAction(APAGAR),
            PendingIntent.FLAG_IMMUTABLE,
        )
        val aviso = aviso("KAI está escuchando", "Di «oye KAI»", Intent(this, MainActivity::class.java))
            .setOngoing(true)
            .addAction(Notification.Action.Builder(null, "Apagar", apagar).build())
            .build()
        if (Build.VERSION.SDK_INT >= 30) {
            startForeground(1, aviso, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } else {
            startForeground(1, aviso)
        }
    }
}
