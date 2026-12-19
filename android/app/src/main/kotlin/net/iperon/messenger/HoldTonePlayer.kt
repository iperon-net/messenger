package net.iperon.messenger

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Сигнал удержания для собеседника, пока наш абонент на другой линии
 * (lib/calls.dart `_playHoldTone`, план 26). Канал `net.iperon.messenger/call_audio`,
 * тот же протокол, что у iOS (AppDelegate.swift, HoldTonePlayer):
 *  - `playHoldTone` → true, когда звук пошёл.
 *
 * Один ассет `flutter_assets/assets/audio/hold.wav` (425 Гц, 0,35 с) играет в
 * поток голосового звонка — маршрут, режим аудио и фокус не трогает. audioplayers
 * здесь не годится: применяет свой контекст глобально (режим аудио, громкая
 * связь), а сигнал звучит посреди разговора.
 */
class HoldTonePlayer(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "net.iperon.messenger/call_audio")
    private var player: MediaPlayer? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "playHoldTone" -> result.success(play())
                else -> result.notImplemented()
            }
        }
    }

    /// Проигрывает один сигнал с начала. `false` — ассет не загрузился либо
    /// плеер испорчен. Работает на потоке канала: загрузка одноразовая и
    /// короткая (11 КБ), повторы — только `seekTo`/`start`.
    private fun play(): Boolean {
        val tone = player ?: load()?.also { player = it } ?: return false
        return try {
            tone.seekTo(0)
            tone.start()
            true
        } catch (_: Exception) {
            // Система могла убить плеер посреди разговора — освобождаем, следующий
            // сигнал загрузит новый.
            tone.release()
            player = null
            false
        }
    }

    /// Новый плеер с загруженным сигналом; `null` — ассет не открылся.
    private fun load(): MediaPlayer? {
        // Плеер создаётся до try: упадёт что-то в загрузке — освобождаем его здесь
        // же, иначе нативные ресурсы зависнут до сборщика мусора.
        val tone = MediaPlayer()
        try {
            tone.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            context.assets.openFd("flutter_assets/assets/audio/hold.wav").use {
                tone.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
            tone.setVolume(0.4f, 0.4f)
            tone.prepare()
            return tone
        } catch (_: Exception) {
            tone.release()
            return null
        }
    }

    fun dispose() {
        player?.release()
        player = null
        channel.setMethodCallHandler(null)
    }
}
