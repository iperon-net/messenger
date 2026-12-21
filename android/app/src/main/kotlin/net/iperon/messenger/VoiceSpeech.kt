package net.iperon.messenger

import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.os.LocaleList
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.speech.RecognitionListener
import android.speech.RecognitionService
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import android.util.Log
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.Locale
import kotlin.math.min

private const val LOG_TAG = "IperonVoice"

/**
 * Голосовое сразу с текстом (план 29, Android) — тот же канал, что и
 * `ios/Runner/VoiceSpeech.swift`. Микрофон держит плагин записи (`record`,
 * `startStream`) и отдаёт звук порциями PCM16 в Dart; Dart возвращает их сюда:
 * `feed` пишет порцию в файл голосового и в трубу, из которой её читает
 * распознаватель Android вместо микрофона (`RecognizerIntent.EXTRA_AUDIO_SOURCE`,
 * API 33+). Плагин `speech_to_text` так не умеет: он слушает микрофон сам, а при
 * двух захватах распознаватель получает тишину (план 28, шаг 7).
 *
 * Канал `net.iperon.messenger/voice_speech` — методы и события как на iOS, плюс:
 * - `supported` → этот Android умеет кормить распознаватель чужим звуком (API 33+,
 *   есть Speech Services by Google или on-device-распознавание); `false` — запись
 *   с текстом недоступна, Android живёт по плану 28;
 * - `start` отказывает `audio_source_unsupported`, если распознаватель уже показал,
 *   что трубу не читает (см. [RecognizerPipe]): тогда же приходит одноимённое
 *   событие `error`, и движок возвращается к плагину и жесту плана 28.
 *
 * Сессия — сегментная (`EXTRA_SEGMENTED_SESSION`): одна на всю запись, каждая
 * фраза — финальный сегмент (`onSegmentResults`), живой текст — `onPartialResults`;
 * конец трубы (`end`) — последний сегмент и статус `done`. Без перезапусков между
 * фразами.
 *
 * Распознаватель — один экземпляр на процесс, заводится заранее (сервис
 * привязывается не мгновенно) и разрушается только в [dispose]: экземпляры
 * `SpeechRecognizer` делят подключение к сервису, и `destroy()` соседнего во
 * время сессии убивает её молча — без `ready`, ошибки и конца (проверено на
 * эмуляторе API 36: сборщик мусора добил распознаватели прошлого запуска).
 * Поэтому и сам мост — один на процесс ([attach]): Activity пересоздаётся,
 * а движок с его слушателем канала событий остаётся прежним.
 *
 * Сервис — Speech Services by Google (`com.google.android.tts`), если он есть
 * в устройстве, иначе on-device-распознаватель по умолчанию. Трубу читает
 * первый, и сразу: холодный сервис — первый черновик через 2,4 с. Его же
 * выбирает Chrome (`SpeechRecognitionImpl`). On-device-по-умолчанию сообщает
 * `ready` почти сразу, а трубу не читает секундами: на Pixel 9 (Android 17,
 * AiAi `C.10.playstore.pixel9`) — ни байта за всю запись в 6,7 с (0.0.718); на
 * эмуляторе (API 36, AiAi `B.0.playstore.pixel6`) — 5 с после простоя и вся
 * первая после загрузки (16 с).
 *
 * Speech Services получает `EXTRA_PREFER_OFFLINE` — предпочтение, а не гарантия
 * API: общедоступного способа привязать on-device-распознаватель к конкретному
 * сервису нет (`createOnDeviceSpeechRecognizer` выбирает только
 * on-device-по-умолчанию). Проверено на эмуляторе (Speech Services 2026-08): сервис остаётся на
 * устройстве и без сети распознаёт с установленной моделью языка, а без модели
 * отвечает «язык недоступен» — в облако не уходит ни офлайн, ни с сетью. Без
 * модели сессия один раз повторяется на языке устройства (см.
 * [retryInDeviceLocale]).
 *
 * Распознавателю звук уходит в его собственном формате — 16 кГц моно PCM16
 * ([ASR_SAMPLE_RATE], пересчёт — [PcmResampler]), файл голосового пишется в
 * частоте записи. Журнал приложения получает события `diagnostic` (Dart пишет
 * их строками): старт сессии, первое доказанное чтение трубы и сводка — читал
 * ли распознаватель трубу, что отвечал. Без них «слушаю, а текста нет»
 * (0.0.717 на Pixel 9) в журнале выглядит как тишина: чтение трубы иначе
 * видно только в logcat.
 */
class VoiceSpeech(private val context: Context, private val messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL).also { it.setMethodCallHandler(this) }
    private val eventChannel = EventChannel(messenger, EVENTS_CHANNEL).also { it.setStreamHandler(this) }
    private var eventSink: EventChannel.EventSink? = null

    /** Файл и трубу трогает один поток: порции идут подряд, а команды — с главного. */
    private val thread = HandlerThread("net.iperon.messenger.voice_speech").also { it.start() }
    private val worker = Handler(thread.looper)
    private val main = Handler(Looper.getMainLooper())

    /** Распознаватель и его сессия — только главный поток (так требует API). */
    private var recognizer: SpeechRecognizer? = null

    /** Сессия начата и не кончена. Вне сессии колбэки — хвост отменённой (после
     * `cancel` через пару миллисекунд приходит `onError(CLIENT)`) — не наши. */
    private var listening = false

    /** Своя копия читающего конца трубы: она у распознавателя с `startListening`,
     * наша закрывается, когда он начал слушать. */
    private var readEnd: ParcelFileDescriptor? = null

    /** Момент нашей последней отмены живой сессии ([SystemClock.uptimeMillis]):
     * новый запрос стартует не раньше [CANCEL_TAIL_MS] после него. */
    private var cancelledAt = 0L

    /** Номер запроса на старт: отмена или новый старт делает отложенный старт чужым. */
    private var startTicket = 0

    /** Текст последнего сегмента сессии: `onResults` с ним — дубль, а не фраза. */
    private var lastSegment: String? = null

    /** Номер сессии — в строках диагностики, чтобы собрать одну сессию в журнале. */
    private var sessionNumber = 0

    /** Счётчики событий распознавателя за сессию — только главный поток. */
    private var events = SessionEvents()

    /** Язык текущей сессии (как получен от движка) и повторялась ли она уже на
     * языке устройства ([retryInDeviceLocale]) — только главный поток. */
    private var sessionLocale: String? = null
    private var localeRetried = false

    /** Языку приложения нет модели на устройстве, и сессия повторилась на языке
     * устройства ([retryInDeviceLocale]): дальнейшие запросы этого языка сразу
     * идут на языке устройства — неудачная сессия стоила бы записям первых
     * десятков миллисекунд звука. Замена — сначала кандидат ([localeCandidateSession]);
     * подтверждает её сессия-кандидат, не отказавшая языком. Главный поток. */
    private var localeSubstitutedFor: String? = null
    private var localeSubstitute: String? = null
    private var localeSubstituteConfirmed = false
    private var localeCandidateSession = 0
    private var localeCandidateRefused = false

    /** Сессия, в которой распознаватель ответил хотя бы раз (результат, ошибка):
     * закрытая труба такой сессии — ожидаемый конец ([afterPump], `CLOSED`).
     * Только главный поток. */
    private var answeredSession = 0

    /** Speech Services by Google найден (или его нет) — ответ PackageManager
     * один раз за процесс. Главный поток (см. [speechService]). */
    private var serviceResolved = false
    private var speechService: ComponentName? = null

    /** Куда уходит труба — строка в журнал (`device: …`). */
    @Volatile
    private var recognizerService: String? = null


    @Volatile
    private var sampleRate = DEFAULT_SAMPLE_RATE

    // Ниже — только поток [worker].
    private var file: AacVoiceFile? = null
    private var fileCaptureId = 0
    private var filePath: String? = null

    /** Частота записи → [ASR_SAMPLE_RATE]; заведётся с первым звуком записи. */
    private var resampler: PcmResampler? = null

    private val pipe = RecognizerPipe { number, afterMs ->
        emit(diagnostic("session $number: recognizer is reading the pipe, first bytes taken $afterMs ms after the start"))
    }
    private var tickScheduled = false

    fun dispose() {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        finishRecognition()
        recognizer?.destroy()
        recognizer = null
        eventSink = null
        worker.post {
            abandonFile()
            pipe.cancel(restarting = false)
        }
        thread.quitSafely()
    }

    // --- MethodChannel ---

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val args = (call.arguments as? Map<*, *>).orEmpty()
        when (call.method) {
            "supported" -> result.success(runCatching { supported() }.getOrDefault(false))
            "openFile" -> {
                val path = args["path"] as? String
                if (path == null) return result.error("args", "path", null)
                val captureId = (args["captureId"] as? Number)?.toInt() ?: 0
                val rate = (args["sampleRate"] as? Number)?.toInt() ?: DEFAULT_SAMPLE_RATE
                val bitRate = (args["bitRate"] as? Number)?.toInt() ?: DEFAULT_BIT_RATE
                sampleRate = rate
                openFile(path, captureId, rate, bitRate, result)
            }
            "closeFile" -> {
                val captureId = (args["captureId"] as? Number)?.toInt()
                if (captureId == null) return result.error("args", "captureId", null)
                closeFile(captureId, result)
            }
            "start" -> {
                val localeId = args["localeId"] as? String
                if (localeId == null) return result.error("args", "localeId", null)
                startRecognition(localeId, result)
            }
            "feed" -> {
                val pcm = args["pcm"] as? ByteArray
                if (pcm == null) return result.error("args", "pcm", null)
                worker.post { write(pcm) }
                result.success(null)
            }
            "end" -> {
                worker.post {
                    val now = SystemClock.elapsedRealtimeNanos()
                    pipe.end(now)
                    afterPump(pipe.pump(now))
                }
                result.success(null)
            }
            "cancel" -> {
                val restarting = args["restarting"] == true
                finishRecognition()
                worker.post { pipe.cancel(restarting) }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    // --- EventChannel ---

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    // --- Поддержка ---

    /** Об устройстве, сервисах распознавания и том, куда уходят трубы — строка
     * в журнал перед первой сессией, один раз за процесс. Собирается на потоке
     * worker при подготовке (`supported`): запросы к PackageManager на старте
     * сессии, на главном потоке, задержали бы начало диктовки. */
    @Volatile
    private var deviceInfo: String? = null
    private var deviceLogged = false

    private fun supported(): Boolean {
        val capable = !audioSourceUnsupported &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            (speechService(context) != null || SpeechRecognizer.isOnDeviceRecognitionAvailable(context))
        // Заводим заранее: первый старт — позже, на нажатии, а сервис привязывается не мгновенно.
        if (capable) createRecognizer()
        worker.post { if (deviceInfo == null) deviceInfo = describeDevice() }
        return capable
    }

    /** Speech Services by Google — его `RecognitionService`, если он есть в устройстве. */
    private fun speechService(context: Context): ComponentName? {
        if (serviceResolved) return speechService
        val found = runCatching {
            @Suppress("DEPRECATION") // флаги числом — на любой версии, в отличие от ResolveInfoFlags
            context.packageManager.queryIntentServices(Intent(RecognitionService.SERVICE_INTERFACE), 0)
                .firstOrNull { it.serviceInfo?.packageName == SPEECH_SERVICES_PACKAGE }
                ?.serviceInfo?.let { ComponentName(it.packageName, it.name) }
        }.getOrNull()
        speechService = found
        serviceResolved = true
        return found
    }

    /**
     * Сервис, которому достаётся труба: Speech Services by Google, если он есть
     * в устройстве, — иначе on-device-распознаватель (API 31+), а без него —
     * системный по умолчанию. Почему не on-device-по-умолчанию первым — см. класс.
     */
    private fun createRecognizer(): SpeechRecognizer {
        recognizer?.let { return it }
        val services = speechService(context)
        val created = if (services != null) {
            SpeechRecognizer.createSpeechRecognizer(context, services)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && SpeechRecognizer.isOnDeviceRecognitionAvailable(context)) {
            SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
        } else {
            SpeechRecognizer.createSpeechRecognizer(context)
        }
        created.setRecognitionListener(listener)
        recognizerService = services?.let { "${it.packageName}/${it.className}" } ?: "on-device default"
        return created.also { recognizer = it }
    }

    // --- Файл голосового и труба (поток worker) ---

    private fun openFile(path: String, captureId: Int, sampleRate: Int, bitRate: Int, result: MethodChannel.Result) {
        worker.post {
            // Прошлый файл не закрыт (запись оборвалась) — закрываем здесь; звук,
            // накопленный с той записи, в новое распознавание не попадает.
            abandonFile()
            // Новый захват — свой пересчёт: частота записи могла измениться.
            resampler = null
            pipe.startAccepting()
            try {
                file = AacVoiceFile(path, sampleRate, bitRate)
                fileCaptureId = captureId
                filePath = path
                main.post { result.success(true) }
            } catch (e: Exception) {
                Log.w(LOG_TAG, "voice: speech file not opened $path", e)
                File(path).delete()
                main.post { result.error("file", e.message, null) }
            }
        }
    }

    private fun closeFile(captureId: Int, result: MethodChannel.Result) {
        worker.post {
            val closing = file
            // Файл чужого захвата (или его уже нет) — закрыть нельзя: запись не спасена.
            if (closing == null || fileCaptureId != captureId) {
                main.post { result.success(null) }
                return@post
            }
            val path = filePath
            file = null
            filePath = null
            try {
                closing.close()
                main.post { result.success(path) }
            } catch (e: Exception) {
                Log.w(LOG_TAG, "voice: speech file not finalized $path", e)
                main.post { result.error(FILE_WRITE_FAILED, e.message, null) }
            }
        }
    }

    /** Прежний файл закрыть дописанным (у iOS его `AVAudioFile` закрывается сам) и забыть. */
    private fun abandonFile() {
        val previous = file
        file = null
        filePath = null
        if (previous == null) return
        try {
            previous.close()
        } catch (e: Exception) {
            Log.w(LOG_TAG, "voice: abandoned speech file not finalized", e)
        }
    }

    private fun write(pcm: ByteArray) {
        file?.write(pcm)
        // Распознавателю — в его формате (16 кГц), файл голосового — в частоте записи.
        val converter = resampler ?: PcmResampler(sampleRate, ASR_SAMPLE_RATE).also { resampler = it }
        afterPump(pipe.write(converter.feed(pcm), SystemClock.elapsedRealtimeNanos()))
    }

    /** Кодировщик или труба взяли не всё сразу — вернуться, когда подвинутся. */
    private fun scheduleTick() {
        if (tickScheduled) return
        tickScheduled = true
        worker.postDelayed({ tick() }, TICK_MS)
    }

    private fun tick() {
        tickScheduled = false
        file?.pump()
        afterPump(pipe.pump(SystemClock.elapsedRealtimeNanos()))
    }

    /** Итог помпы трубы ([RecognizerPipe.Outcome]) — на потоке worker. Вердикты
     * относятся к сессии трубы, а не к той, что слушает сейчас: ответ сервиса
     * приходит через binder, и между ним и `pipe.sessionOver()` в старую трубу
     * ещё пишут — закрытая труба кончившейся сессии ожидаема. */
    private fun afterPump(outcome: RecognizerPipe.Outcome) {
        val number = outcome.number
        when (outcome.state) {
            RecognizerPipe.State.BACKED_UP -> scheduleTick()
            // Полная труба не опустошалась 20 с — вердикт о живой сессии, чьей она и была.
            RecognizerPipe.State.UNSUPPORTED -> main.post { if (listening && number == sessionNumber) refuseAudioSource() }
            // Закрыл свой конец, ни байта не взяв. Вердикт — не сразу: следом придёт
            // ответ сервиса (ошибка, результат) или наша отмена закроет её саму.
            // Сессия через [CLOSED_VERDICT_MS] всё ещё наша и ответа не было —
            // распознаватель трубу не читает. Отвечавший раньше (черновик, сегмент)
            // и не кончивший сессию — ждём ещё [CLOSED_ANSWER_MS] ([closedAfterAnswer]).
            RecognizerPipe.State.CLOSED -> main.postDelayed({
                if (!listening || number != sessionNumber) return@postDelayed
                if (answeredSession < number) refuseAudioSource() else closedAfterAnswer(number)
            }, CLOSED_VERDICT_MS)
            // Замолчал или закрыл трубу после чтения: для движка — конец фразы, запрос
            // начнётся заново и заберёт накопленный звук. Кончившуюся с ответом
            // сессию не трогаем — закрытая труба там ожидаема.
            RecognizerPipe.State.STALLED, RecognizerPipe.State.DEAD -> main.post {
                if (listening && number == sessionNumber) {
                    die(if (outcome.state == RecognizerPipe.State.STALLED) "stalled" else "pipe closed by recognizer")
                }
            }
            else -> if (file?.pending == true) scheduleTick()
        }
    }

    /** Распознаватель закрыл свой конец трубы, уже ответив в этой сессии (черновик,
     * сегмент), но сессию так и не кончил: финал за ним приходит миллисекундами.
     * Ещё через [CLOSED_ANSWER_MS] сессия та же и слушает — она умерла без конца:
     * кончаем её как умершую (конец фразы для движка, запрос начнётся заново и
     * заберёт накопленный звук), мост не отказываем — трубу этот сервис читает.
     * Главный поток. */
    private fun closedAfterAnswer(number: Int) {
        main.postDelayed({
            if (listening && number == sessionNumber) die("pipe closed by recognizer after an answer")
        }, CLOSED_ANSWER_MS)
    }

    /** Сессия умерла без конца (замолчала, закрыла трубу, не ответив): нативный
     * запрос гасим, а не просто забываем о нём — сервис может считать его живым,
     * и новый запрос получил бы «занято», а поздний ответ старого пришёл бы в новую
     * сессию. Для движка это конец фразы: запрос начнётся заново и заберёт
     * накопленный звук; старт ждёт «хвоста» отмены ([CANCEL_TAIL_MS]). Главный поток. */
    private fun die(reason: String) {
        finishRecognition(reason)
        emit(error("error_speech_timeout"))
    }

    /** Распознаватель не читает трубу: этому устройству запись с текстом
     * недоступна до перезапуска приложения. Главный поток; живую сессию гасим и
     * объявляем движку отказ. [session] — номер сессии, по которой вынесен
     * вердикт (правило 12 с): вердикт о конченной записи не рвёт новую, её
     * пользователь успел начать, — та закончится сама, а следующий старт уже
     * откажет; без номера — вердикт о живой сессии (полная труба 20 с или
     * закрытая без ответа). */
    private fun refuseAudioSource(session: Int? = null) {
        audioSourceUnsupported = true
        // Вердикт о конченной записи, а уже слушает новая: её не рвём.
        if (listening && session != null && session != sessionNumber) return
        if (listening) {
            finishRecognition()
            emit(error(UNSUPPORTED))
        }
        // Экземпляр больше не нужен — гасим до того, как движок вернётся к плагину
        // со своими; без сессии тоже: простаивающий держал бы сервис.
        recognizer?.destroy()
        recognizer = null
    }

    // --- Распознаватель (главный поток) ---

    private fun startRecognition(localeId: String, result: MethodChannel.Result) {
        if (audioSourceUnsupported) {
            return result.error(UNSUPPORTED, "speech recognizer does not read the recording audio", null)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // Новый запрос движка: повтор на языке устройства снова в запасе. Языку
            // приложения модель уже отказывала, и язык устройства затем ответил —
            // сразу на языке устройства.
            localeRetried = false
            settleLocaleCandidate()
            val substitute = localeSubstitute
            if (localeSubstituteConfirmed && substitute != null && localeSubstitutedFor == localeId) {
                startAfterTail(substitute, result, localeId)
            } else {
                startAfterTail(localeId, result, null)
            }
        } else {
            result.error(UNSUPPORTED, "Android below 13 gives the recognizer no audio source", null)
        }
    }

    /** Ответ сервиса на отмену — «хвост» погашенной сессии (ошибка «клиент»,
     * последний сегмент, конец) — приходит через несколько миллисекунд и
     * пришёлся бы на уже новый запрос. Новый старт ждёт его; звук до старта
     * копится в мосту и достаётся новому запросу первым. Отмена или новый старт
     * за время ожидания делает отложенный старт чужим. */
    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private fun startAfterTail(localeId: String, result: MethodChannel.Result, forLocale: String?) {
        finishRecognition()
        val tail = CANCEL_TAIL_MS - (SystemClock.uptimeMillis() - cancelledAt)
        if (tail <= 0) {
            startSession(localeId, result, forLocale)
            return
        }
        val ticket = startTicket
        main.postDelayed({ if (ticket == startTicket) startSession(localeId, result, forLocale) else result.success(false) }, tail)
    }

    /** Сам запрос: своя труба — она и кончает сессию (конец трубы). */
    /** [forLocale] — язык движка, которому на устройстве нет модели: сессия идёт
     * на [localeId] вместо него (см. [retryInDeviceLocale]) — строка в журнале. */
    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private fun startSession(localeId: String, result: MethodChannel.Result, forLocale: String?) {
        // Старт мог ждать «хвоста» прошлой отмены — за это время распознаватель мог отказаться от трубы.
        if (audioSourceUnsupported) return result.error(UNSUPPORTED, "speech recognizer does not read the recording audio", null)
        val (read, write) = try {
            ParcelFileDescriptor.createPipe()
        } catch (e: IOException) {
            return result.error("pipe", e.message, null)
        }
        // Без блокировки — до старта распознавателя: не вышло — отказ, а не
        // сессия, которую никто не закормит.
        try {
            nonBlocking(write)
        } catch (e: ErrnoException) {
            runCatching { read.close() }
            runCatching { write.close() }
            return result.error("pipe", e.message, null)
        }
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, localeId)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, read)
            // Формат трубы — документированные значения по умолчанию: их ждёт и
            // распознаватель, который эти экстра-параметры читает, и тот, что
            // их игнорирует (16 кГц ему и так подаём — см. [PcmResampler]).
            putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_SAMPLING_RATE, ASR_SAMPLE_RATE)
            putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_CHANNEL_COUNT, 1)
            putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_ENCODING, AudioFormat.ENCODING_PCM_16BIT)
            // Одна сессия на всю запись: фраза — сегмент, конец трубы — конец сессии.
            putExtra(RecognizerIntent.EXTRA_SEGMENTED_SESSION, RecognizerIntent.EXTRA_AUDIO_SOURCE)
        }
        try {
            createRecognizer().startListening(intent)
        } catch (e: Exception) {
            runCatching { read.close() }
            runCatching { write.close() }
            return result.error("start", e.message, null)
        }
        readEnd = read
        lastSegment = null
        listening = true
        sessionLocale = localeId
        val number = ++sessionNumber
        // Повтор на языке устройства — сессия-кандидат: подтвердит замену, если не откажет языком.
        if (result is LocaleRetry && localeCandidateSession == -1) localeCandidateSession = number
        val startedAt = SystemClock.elapsedRealtimeNanos()
        events = SessionEvents().also { it.startedAt = startedAt }
        // Слушатель канала событий движка уже есть (через него идёт и старт), —
        // при подготовке его ещё могло не быть, и строка потерялась бы.
        val device = deviceInfo
        if (!deviceLogged && device != null) {
            deviceLogged = true
            emit(diagnostic("device: $device"))
        }
        val instead = if (forLocale == null) "" else " for $forLocale (no language model on the device)"
        emit(diagnostic("session $number start: locale $localeId$instead, audio $sampleRate Hz to the recognizer as $ASR_SAMPLE_RATE Hz mono PCM16"))
        // Распознаватель готовится до четверти секунды, а звук идёт сейчас: труба
        // принимает его с запасом (64 КБ — две секунды звука распознавателя).
        worker.post {
            // Повтор на языке устройства продолжает ту же запись — и её конец, если он пришёлся на отказ.
            pipe.attach(write, number, startedAt, keepEnd = result is LocaleRetry)
            scheduleTick()
        }
        result.success(true)
    }

    /** Что за устройство и какие сервисы распознавания в нём: строка в журнале —
     * по ней сравнивают телефон с эмулятором. Любой поток (см. [deviceInfo]). */
    private fun describeDevice(): String {
        val pm = context.packageManager
        val services = runCatching {
            @Suppress("DEPRECATION") // флаги числом — на любой версии, в отличие от ResolveInfoFlags
            pm.queryIntentServices(Intent(RecognitionService.SERVICE_INTERFACE), 0)
                .mapNotNull { info ->
                    val version = runCatching { pm.getPackageInfo(info.serviceInfo.packageName, 0).versionName }.getOrNull()
                    "${info.serviceInfo.packageName}/${info.serviceInfo.name} ${version ?: "?"}"
                }
        }.getOrDefault(emptyList())
        return "${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT}), " +
            "recognition services ${services.joinToString(", ", "[", "]")}, pipes to ${recognizerService ?: "none"}"
    }

    /**
     * Сервис не знает языка сессии (`ERROR_LANGUAGE_UNAVAILABLE`,
     * `ERROR_LANGUAGE_NOT_SUPPORTED`): модели языка на устройстве нет — Speech
     * Services без скачанного пакета отвечает так сразу после `ready`. Один раз
     * за запрос движка сессия повторяется на языке устройства: при приложении
     * на другом языке говорят чаще всего на языке системы, и дальнейшие запросы
     * этого языка идут на нём сразу, как только повтор подтвердит замену
     * ([settleLocaleCandidate]). Повтор — тоже с ошибкой, её получит движок.
     * Звук записи с начала сессии возвращается повтору (`RecognizerPipe.replayFailed`):
     * первая запись процесса не теряет первых слов, конец звука (`end`) переживает
     * отказавшую сессию. `true` — ошибку движку пересылать не нужно. Главный поток.
     */
    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private fun retryInDeviceLocale(error: Int): Boolean {
        if (!isLanguageError(error) || localeRetried) return false
        val current = sessionLocale ?: return false
        val device = LocaleList.getDefault().get(0).toLanguageTag()
        if (Locale.forLanguageTag(current).language.equals(Locale.forLanguageTag(device).language, ignoreCase = true)) return false
        localeRetried = true
        localeSubstitutedFor = current
        localeSubstitute = device
        localeSubstituteConfirmed = false
        localeCandidateSession = -1
        localeCandidateRefused = false
        // Раньше сводки: прочитанное отказавшей сессией возвращается повтору. К этому
        // моменту труба могла уже отпустить сессию — сервис закрыл свой конец раньше,
        // чем его отказ дошёл до нас, — поэтому повтор ищет её по номеру.
        val failed = sessionNumber
        worker.post { pipe.replayFailed(failed) }
        sessionOver("error ${errorMessage(error)}, retrying in $device")
        startAfterTail(device, LocaleRetry(), current)
        return true
    }

    /** Кандидат на замену языка отжил свою сессию (новый запрос движка приходит,
     * когда прошлая кончилась): отказал языком — замены не будет, иначе — язык
     * устройства работает, запоминаем. Кандидат, так и не начавшийся (его старт
     * ждал «хвоста» отмены и был отменён), не считается. Главный поток. */
    private fun settleLocaleCandidate() {
        val candidate = localeCandidateSession
        if (candidate == 0) return
        if (candidate > 0 && !localeCandidateRefused) localeSubstituteConfirmed = true else forgetLocaleSubstitute()
        localeCandidateSession = 0
    }

    /** Сессия на языке устройства отказала языком: кандидат не подтвердится,
     * подтверждённая замена больше не работает — забываем. Главный поток. */
    private fun refuseLocaleSubstitute() {
        if (localeCandidateSession == sessionNumber) localeCandidateRefused = true
        if (localeSubstituteConfirmed) forgetLocaleSubstitute()
    }

    private fun forgetLocaleSubstitute() {
        localeSubstitutedFor = null
        localeSubstitute = null
        localeSubstituteConfirmed = false
        localeCandidateSession = 0
        localeCandidateRefused = false
    }

    @RequiresApi(Build.VERSION_CODES.S)
    private fun isLanguageError(error: Int): Boolean =
        error == SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE || error == SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED

    /** Повтор на языке устройства ([retryInDeviceLocale]): движку достаточно
     * первой сессии («слушаю» уже ушло), отказы повтора движок получает как есть. */
    private inner class LocaleRetry : MethodChannel.Result {
        /** `false` — старт ждал «хвоста» отмены и был отменён: кандидат не состоялся. */
        override fun success(result: Any?) {
            if (result == false && localeCandidateSession == -1) forgetLocaleSubstitute()
        }

        override fun error(code: String, message: String?, details: Any?) {
            // Повтор не начался. Отказ моста («не читает трубу») движок узнаёт по коду
            // и уходит к плагину; прочее (не завелась труба, старт бросил) — как сбой
            // старта: у движка одна повторная попытка, дальше тост.
            forgetLocaleSubstitute()
            emit(this@VoiceSpeech.error(if (code == UNSUPPORTED) UNSUPPORTED else "error_client"))
        }

        override fun notImplemented() {
            error("", null, null)
        }
    }

    /** Конец распознавания: отменённого или закончившегося самого. Отложенный
     * старт ([startAfterTail]) тоже гасим — его запрос уже отменён или сменён. */
    private fun finishRecognition(reason: String = "cancelled") {
        startTicket++
        val wasListening = listening
        listening = false
        closeReadEnd()
        // Живую — гасим: сервис ответит «хвостом» (см. [CANCEL_TAIL_MS]); отменять
        // idle-распознаватель незачем.
        if (wasListening) {
            cancelledAt = SystemClock.uptimeMillis()
            recognizer?.cancel()
            summarize(reason)
        }
    }

    /** Сессия кончилась сама (конец трубы, сбой, предел сервиса): распознаватель
     * свой конец трубы закрыл — дальше звук копится до следующего запроса, иначе
     * порции упирались бы в закрытую трубу, а движок ждал бы их в новом запросе. */
    private fun sessionOver(reason: String) {
        if (!listening) return
        listening = false
        closeReadEnd()
        summarize(reason)
    }

    /** Сессия кончилась ([reason]): строка в журнал — что распознаватель делал
     * с трубой и что отвечал. Труба отпускается здесь же (поток worker): звук
     * копится до следующего запроса. Распознаватель, который за несколько
     * записей подряд не взял из трубы ни байта, — не читает её вовсе: устройство
     * переходит к плагину ([RecognizerPipe.sessionOver]). */
    private fun summarize(reason: String) {
        val number = sessionNumber
        val seen = events.toString()
        worker.post {
            val starved = pipe.sessionOver()
            val ended = pipe.lastSession
            val pipeSummary = if (ended?.number == number) ended.describe() else "no pipe"
            emit(diagnostic("session $number over ($reason): $pipeSummary, $seen"))
            if (starved) main.post { refuseAudioSource(number) }
        }
    }

    private fun closeReadEnd() {
        val end = readEnd ?: return
        readEnd = null
        try {
            end.close()
        } catch (e: IOException) {
            Log.w(LOG_TAG, "voice: pipe read end not closed", e)
        }
    }

    private val listener = object : RecognitionListener {
        override fun onReadyForSpeech(params: Bundle?) {
            if (!listening) return
            events.readyAt = SystemClock.elapsedRealtimeNanos()
            // Своя копия читающего конца больше не нужна: закрытый распознавателем конец трубы теперь виден как ошибка записи.
            closeReadEnd()
            emit(status("listening"))
        }

        override fun onBeginningOfSpeech() {
            if (listening) events.speechStarts++
        }

        override fun onRmsChanged(rmsdB: Float) {
            if (listening && events.rms < 9_999) events.rms++
        }

        override fun onBufferReceived(buffer: ByteArray?) {
            if (listening) events.buffers++
        }

        override fun onEndOfSpeech() {
            if (listening) events.speechEnds++
        }

        override fun onError(error: Int) {
            if (!listening) return
            val message = errorMessage(error)
            events.error = message
            answeredSession = sessionNumber
            // Сессии — только с API 33. Модели языка сессии на устройстве нет:
            // замена языка не работает, а запрос повторится на языке устройства —
            // без ошибки движку.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && isLanguageError(error)) {
                refuseLocaleSubstitute()
                if (retryInDeviceLocale(error)) return
            }
            sessionOver("error $message")
            emit(this@VoiceSpeech.error(message))
        }

        override fun onResults(results: Bundle?) {
            if (!listening) return
            answeredSession = sessionNumber
            events.results++
            // Сегментная сессия отдаёт фразы сегментами и кончается сама; `onResults`
            // с текстом последнего сегмента — дубль. Другой текст — распознаватель
            // сессию сегментов не ведёт: фраза одна, дальше — новая сессия.
            val words = recognized(results)
            if (words == lastSegment) return
            sessionOver("results")
            emitResult(words, results, isFinal = true)
            emit(status("done"))
        }

        override fun onPartialResults(partialResults: Bundle?) {
            if (!listening) return
            answeredSession = sessionNumber
            events.partials++
            emitResult(partialResults, isFinal = false)
        }

        override fun onEvent(eventType: Int, params: Bundle?) {}

        override fun onSegmentResults(segmentResults: Bundle) {
            if (!listening) return
            answeredSession = sessionNumber
            events.segments++
            val words = recognized(segmentResults)
            lastSegment = words
            if (words.isNotEmpty()) emitResult(segmentResults, isFinal = true) // пустой сегмент — тишина
        }

        override fun onEndOfSegmentedSession() {
            if (!listening) return
            answeredSession = sessionNumber
            events.segmentEnds++
            sessionOver("end of segmented session")
            emit(status("done"))
        }
    }

    // --- События ---

    private fun emit(event: Map<String, Any>) {
        // Колбэки распознавателя уже на главном; из рабочего потока — пересылаем.
        main.post { eventSink?.success(event) }
    }

    private fun status(value: String): Map<String, Any> = mapOf("event" to "status", "value" to value)

    private fun error(message: String): Map<String, Any> =
        mapOf("event" to "error", "message" to message, "permanent" to true)

    /** Строка для журнала приложения (Dart пишет её как есть): не событие
     * распознавания — движок его только записывает. */
    private fun diagnostic(text: String): Map<String, Any> = mapOf("event" to "diagnostic", "text" to text)

    private fun emitResult(bundle: Bundle?, isFinal: Boolean) = emitResult(recognized(bundle), bundle, isFinal)

    private fun emitResult(words: String, bundle: Bundle?, isFinal: Boolean) {
        val confidence = bundle?.getFloatArray(SpeechRecognizer.CONFIDENCE_SCORES)?.firstOrNull() ?: 0f
        emit(
            mapOf(
                "event" to "result",
                "final" to isFinal,
                "alternates" to listOf(mapOf("words" to words, "confidence" to confidence.toDouble())),
            )
        )
    }

    private fun recognized(bundle: Bundle?): String =
        bundle?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.trim().orEmpty()

    /** Словарь ошибок — как у плагина `speech_to_text`: движок различает их теми же кодами. */
    private fun errorMessage(code: Int): String = when (code) {
        SpeechRecognizer.ERROR_AUDIO -> "error_audio_error"
        SpeechRecognizer.ERROR_CLIENT -> "error_client"
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "error_permission"
        SpeechRecognizer.ERROR_NETWORK -> "error_network"
        SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "error_network_timeout"
        SpeechRecognizer.ERROR_NO_MATCH -> "error_no_match"
        SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "error_busy"
        SpeechRecognizer.ERROR_SERVER -> "error_server"
        SpeechRecognizer.ERROR_SERVER_DISCONNECTED -> "error_server_disconnected"
        SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "error_speech_timeout"
        SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED -> "error_language_not_supported"
        SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE -> "error_language_unavailable"
        SpeechRecognizer.ERROR_TOO_MANY_REQUESTS -> "error_too_many_requests"
        else -> "error_unknown ($code)"
    }

    companion object {
        const val METHOD_CHANNEL = "net.iperon.messenger/voice_speech"
        const val EVENTS_CHANNEL = "net.iperon.messenger/voice_speech/events"
        const val DEFAULT_SAMPLE_RATE = 44100
        const val DEFAULT_BIT_RATE = 32000
        const val FILE_WRITE_FAILED = "file_write_failed"
        const val UNSUPPORTED = "audio_source_unsupported"

        /** Частота звука, который уходит распознавателю в трубу: документированный
         * формат `EXTRA_AUDIO_SOURCE` по умолчанию (звук записи пересчитывается —
         * см. [PcmResampler]). */
        const val ASR_SAMPLE_RATE = 16000

        /** Пакет Speech Services by Google — его распознаватель читает трубу (см. класс). */
        const val SPEECH_SERVICES_PACKAGE = "com.google.android.tts"

        /** Пауза между попытками дописать кодировщик и трубу. */
        const val TICK_MS = 100L

        /** Ответ сервиса распознавателя на отмену — «хвост» погашенного запроса:
         * ошибка «клиент», иногда последний сегмент с концом сессии. На эмуляторе
         * API 36 приходит через 2–30 мс; пришёлся бы на уже новый запрос, поэтому
         * тот стартует не раньше. */
        const val CANCEL_TAIL_MS = 100L

        /** Есть ли в устройстве сервис распознавания речи: без него не работает
         * ни запись с текстом, ни жест «Текст» (план 28). Для переключателя в
         * настройках (план 31) — экземпляр распознавателя не нужен. */
        fun hasRecognitionService(context: Context): Boolean = SpeechRecognizer.isRecognitionAvailable(context)

        /** Распознаватель закрыл свой конец трубы, ни байта не взяв: столько ждём
         * его ответа (ошибка, результат) или нашей отмены, прежде чем решить, что
         * трубу он не читает. */
        const val CLOSED_VERDICT_MS = 200L

        /** Закрыл свой конец, уже ответив в сессии (черновик, сегмент), и не кончил
         * её: столько ещё ждём финала — он приходит миллисекундами (конец трубы —
         * сегмент и конец сессии за 17–30 мс). Тишина — сессия умерла без конца. */
        const val CLOSED_ANSWER_MS = 1000L

        /** Распознаватель показал, что не читает трубу: на этом процессе запись с
         * текстом больше не предлагают. */
        @Volatile
        var audioSourceUnsupported = false

        // Контекст внутри — только application (см. [attach]), не Activity.
        @SuppressLint("StaticFieldLeak")
        private var current: VoiceSpeech? = null

        /** Мост для движка — один на процесс, как сам движок (`MainActivity` держит
         * кэшированный): для того же движка — тот же экземпляр (второй остался бы
         * без событий: слушатель канала в Dart не слушает его заново, а второй
         * распознаватель глушит сессии первого — см. класс), для другого — новый,
         * прежний гасим. Главный поток. */
        fun attach(context: Context, messenger: BinaryMessenger): VoiceSpeech {
            val existing = current
            if (existing != null && existing.messenger === messenger) return existing
            existing?.dispose()
            return VoiceSpeech(context.applicationContext, messenger).also { current = it }
        }
    }
}

/** Счётчики событий распознавателя за сессию — только главный поток (`VoiceSpeech`):
 * строка сводки в журнале показывает, слышал ли распознаватель речь и что отвечал. */
private class SessionEvents {
    var startedAt = 0L
    var readyAt = 0L
    var speechStarts = 0
    var speechEnds = 0
    var rms = 0
    var buffers = 0
    var partials = 0
    var segments = 0
    var results = 0
    var segmentEnds = 0
    var error: String? = null

    override fun toString(): String = buildString {
        if (readyAt == 0L) append("no ready") else append("ready ").append((readyAt - startedAt) / 1_000_000).append(" ms after the start")
        append(", speech starts ").append(speechStarts).append(", rms ").append(rms).append(", buffers ").append(buffers)
        append(", drafts ").append(partials).append(", final segments ").append(segments)
        append(", results ").append(results).append(", segment ends ").append(segmentEnds)
        append(", error ").append(error ?: "none")
    }
}

/** Труба — без блокировки (`O_NONBLOCK`): писатель никогда не ждёт читателя. */
@RequiresApi(Build.VERSION_CODES.R)
private fun nonBlocking(write: ParcelFileDescriptor) {
    val fd = write.fileDescriptor
    Os.fcntlInt(fd, OsConstants.F_SETFL, Os.fcntlInt(fd, OsConstants.F_GETFL, 0) or OsConstants.O_NONBLOCK)
}

/**
 * Файл голосового из порций PCM16 моно — AAC-LC в `.m4a`, как обычное голосовое
 * в `record_android` (`AacFormat`, `MediaCodecEncoder`): та же частота и тот же
 * битрейт, плейер и пузырь не отличают. Один поток. Ошибки записи запоминает и
 * отдаёт [close]: испорченное голосовое не отправляют.
 */
private class AacVoiceFile(path: String, sampleRate: Int, bitRate: Int) {
    private val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, sampleRate, 1).apply {
        setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
        setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
    }
    private val codec: MediaCodec
    private val muxer: MediaMuxer
    private val info = MediaCodec.BufferInfo()
    private val bytesPerSecond = sampleRate * 2L

    /** Порции, которых кодировщик ещё не принял. */
    private val waiting = ChunkQueue()
    private var inputPosition = 0L
    private var maxChunk = 0L
    private var track = -1
    private var started = false
    private var failure: Exception? = null

    init {
        var encoder: MediaCodec? = null
        try {
            encoder = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
            encoder.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            encoder.start()
            muxer = MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            codec = encoder
        } catch (e: Exception) {
            runCatching { encoder?.release() }
            throw e
        }
    }

    /** Кодировщик не всё принял: порции остались. */
    val pending: Boolean get() = !waiting.isEmpty

    fun write(pcm: ByteArray) {
        // Уже не пишется — сбой объявит [close]; копить звук до конца записи незачем.
        if (failure != null) return
        maxChunk = maxOf(maxChunk, pcm.size.toLong())
        waiting.add(pcm)
        pump()
    }

    fun pump() {
        if (failure != null) return
        try {
            feed()
            drain(untilEnd = false)
            // Один большой кусок — не зависание; несколько секунд звука — зависание.
            check(waiting.bytes <= bytesPerSecond * MAX_PENDING_SECONDS + maxChunk) { "codec stopped taking input" }
        } catch (e: Exception) {
            failure = e
            waiting.clear()
        }
    }

    /** Дописать конец и закрыть; бросает, если файл не вышел целиком. Освобождает всегда. */
    fun close() {
        try {
            failure?.let { throw it }
            endStream()
            check(started) { "no audio encoded" }
            muxer.stop()
        } finally {
            release()
        }
    }

    private fun feed() {
        while (!waiting.isEmpty) {
            // Свободных буферов нет — примет позже (pump по таймеру).
            val index = codec.dequeueInputBuffer(0)
            if (index < 0) return
            feedInto(index)
        }
    }

    /** Один буфер кодировщика — из нескольких порций (мелкая порция на буфер голодила бы кодировщик). */
    private fun feedInto(index: Int) {
        val buffer = codec.getInputBuffer(index) ?: throw IOException("codec input buffer is gone")
        var size = 0
        while (!waiting.isEmpty && buffer.hasRemaining()) {
            val head = waiting.first()
            val count = min(buffer.remaining(), head.size - waiting.offset)
            buffer.put(head, waiting.offset, count)
            waiting.consume(count)
            size += count
        }
        codec.queueInputBuffer(index, 0, size, timestampUs(), 0)
        inputPosition += size
    }

    private fun endStream() {
        var idle = 0
        while (true) {
            val index = codec.dequeueInputBuffer(DEQUEUE_TIMEOUT_US)
            if (index < 0) {
                check(++idle < MAX_IDLE_WAITS) { "codec stopped taking input" }
                drain(untilEnd = false)
                continue
            }
            if (waiting.isEmpty) {
                codec.queueInputBuffer(index, 0, 0, timestampUs(), MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                break
            }
            feedInto(index)
            drain(untilEnd = false)
        }
        drain(untilEnd = true)
    }

    private fun drain(untilEnd: Boolean) {
        var idle = 0
        while (true) {
            val index = codec.dequeueOutputBuffer(info, if (untilEnd) DEQUEUE_TIMEOUT_US else 0)
            when {
                index == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                    if (!untilEnd) return
                    // Конец потока так и не вышел: файл без последних кадров, но целостный — не виснем.
                    if (++idle >= MAX_IDLE_WAITS) {
                        Log.w(LOG_TAG, "voice: end of stream never left the codec")
                        return
                    }
                }

                index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> if (!started) {
                    track = muxer.addTrack(codec.outputFormat)
                    muxer.start()
                    started = true
                }

                index >= 0 -> {
                    idle = 0
                    if (info.size != 0 && (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                        check(started) { "codec gave audio before its format" }
                        val buffer = codec.getOutputBuffer(index) ?: throw IOException("codec output buffer is gone")
                        muxer.writeSampleData(track, buffer, info)
                    }
                    codec.releaseOutputBuffer(index, false)
                    if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) return
                }
            }
        }
    }

    private fun timestampUs(): Long = inputPosition * 1_000_000L / bytesPerSecond

    private fun release() {
        try {
            codec.stop()
        } catch (_: Exception) {
            // Не запускался или сбойнул — освобождаем как есть.
        } finally {
            codec.release()
        }
        muxer.release()
    }

    private companion object {
        /** Только `close` ждёт кодировщик: короткие ожидания, ~2 с подряд — завис. */
        const val DEQUEUE_TIMEOUT_US = 10_000L
        const val MAX_IDLE_WAITS = 200

        /** Кодировщик не принял столько звука — завис (файл с дырой не спасён). */
        const val MAX_PENDING_SECONDS = 3L
    }
}

/**
 * Пишущий конец трубы распознавателя — без блокировки (`O_NONBLOCK`): кодировщик
 * файла никогда не ждёт распознавателя. Звук, который труба не приняла, копится и
 * дописывается, когда распознаватель его заберёт. Один поток.
 *
 * @param onReading распознаватель впервые доказанно забрал звук из трубы
 * ([Session.consumed]): номер сессии и сколько миллисекунд прошло от её старта.
 */
private class RecognizerPipe(private val onReading: (number: Int, afterMs: Long) -> Unit) {
    enum class State {
        /** Трубы нет: звук (после `cancel` с `restarting`) копится до следующей сессии. */
        IDLE,

        /** Весь звук в трубе. */
        FLOWING,

        /** Труба полна: распознаватель отстаёт — вернуться позже. */
        BACKED_UP,

        /** Полная труба [COLD_START_NS] не опустошается: слушает микрофон, а не трубу. */
        UNSUPPORTED,

        /** Забирал звук и замолчал на [STALL_NS]: сессия умерла без ответа. */
        STALLED,

        /** Забирал звук и закрыл свой конец трубы, не сообщив о конце сессии. */
        DEAD,

        /** Закрыл свой конец трубы, ни байта не взяв: ответит ошибкой или
         * результатом — конец ожидаем; молчит — не читает трубу. Вердикт — в
         * `VoiceSpeech.afterPump`, с отсрочкой на ответ; ответившему раньше, но
         * не кончившему сессию, — ещё отсрочка (`VoiceSpeech.closedAfterAnswer`). */
        CLOSED,
    }

    /** Итог помпы: состояние и номер сессии трубы, к которой оно относится, —
     * на главном потоке сверяют с той, что слушает сейчас. */
    class Outcome(val state: State, val number: Int)

    /** Одна сессия — своя труба; итоги ([describe]) уходят в журнал. */
    class Session(val write: ParcelFileDescriptor, val number: Int, val startedAt: Long) {
        /** Труба была полна: распознаватель отстаёт. */
        var full = false

        /** Забрал ли распознаватель хоть байт. Успешная запись — не доказательство:
         * она лишь заполняет буфер трубы (64 КБ — две секунды звука распознавателя).
         * Доказательство одно: после полной трубы в неё снова влезло — место
         * освободил только читатель. */
        var taken = false

        /** Байт, вошедших в трубу за сессию. */
        var written = 0L

        /** Труба впервые стала полной ([SystemClock.elapsedRealtimeNanos]); 0 — не была. */
        var fullSince = 0L

        /** Чтение доказано (см. [consumed]); 0 — не доказано. */
        var readSince = 0L

        /** Конец трубы доставлен: всё сказанное влезло, труба закрыта. */
        var closed = false

        /** Сессия кончилась ([SystemClock.elapsedRealtimeNanos]). */
        var endedAt = 0L

        /** Звук, который труба так и не приняла, на конец сессии; -1 — сессия ещё идёт. */
        var pendingAtEnd = -1L

        /** Учтена правилом «не читает» ([account]) — один раз. */
        var accounted = false

        /** Звук, поданный в трубу этой сессии с её первого байта, — те же массивы,
         * до [REPLAY_LIMIT]: сессия откажет языком — прочитанное вернётся повтору
         * (см. [replayFailed]). Держится до следующего старта или отмены: отказ
         * приходит и на уже отпущенную сессию. */
        val fed = ChunkQueue()

        /** В трубу вошло больше её объёма — место освобождал читатель (после
         * полной трубы — см. [taken]). Объём меряем, а не предполагаем: страница
         * 16 КБ даёт и 256 КБ. */
        val consumed: Boolean get() = taken || written > pipeCapacity

        /** Строка журнала: читал ли распознаватель трубу и сколько звука потерялось. */
        fun describe(): String = buildString {
            append((endedAt - startedAt) / 1_000_000).append(" ms, in pipe ").append(written).append(" B, waiting ").append(pendingAtEnd)
            append(" B, pipe ").append(pipeCapacity).append(" B, ")
            if (readSince == 0L) append("reading not proven") else append("reading proven ").append((readSince - startedAt) / 1_000_000).append(" ms after the start")
            if (fullSince != 0L) append(", pipe full since ").append((fullSince - startedAt) / 1_000_000).append(" ms")
            append(if (closed) ", audio closed" else ", audio not closed")
        }
    }

    private var session: Session? = null

    /** Последняя кончившаяся сессия — её итоги пишет [VoiceSpeech]. */
    var lastSession: Session? = null
        private set

    /** Читал ли распознаватель трубу хоть в одной сессии процесса, и сколько
     * полная труба ждала его в сессиях, где он не читал (см. [STARVED_NS]). */
    private var everRead = false
    private var unreadFullNs = 0L

    /** Звук сессии, не влезший в трубу. */
    private val waiting = ChunkQueue()

    /** Звук между сессиями (перезапуск после сбоя): достанется следующей. */
    private val carry = ChunkQueue()

    /** Звук, возвращённый повтору после отказа языка (см. [replayFailed]): не в
     * [carry] — та укорачивается до [CARRY_LIMIT] каждой новой порцией, а это
     * начало записи. Достанется следующей сессии первым. */
    private val replay = ChunkQueue()

    /** Из [carry] выбрасывалось старое с прошлой сессии: её хвост уцелел не целиком,
     * начало записи с ним не склеить (см. [replayFailed]). */
    private var carryDropped = false
    private var accepting = false
    private var ended = false
    private var stalledSince = 0L
    private var endDeadline = 0L

    fun startAccepting() {
        carry.clear()
        carryDropped = false
        replay.clear()
        forgetFed(lastSession)
        accepting = true
        ended = false
    }

    /** Труба уже без блокировки (см. `nonBlocking`): писатель не ждёт читателя.
     * [keepEnd] — сессия повторяет запись, чей звук уже кончился (`end` пришёлся
     * на отказавшую языком сессию): конец звука не снимается, повтор заберёт
     * накопленное и закроет трубу; обычный запрос начинает запись заново. */
    fun attach(write: ParcelFileDescriptor, number: Int, startedAt: Long, keepEnd: Boolean) {
        detach()
        // Решение о повторе прошлая сессия уже получила (`replayFailed` приходит раньше).
        forgetFed(lastSession)
        val current = Session(write, number, startedAt)
        session = current
        if (!keepEnd) ended = false
        stalledSince = 0
        behind = false
        // Сказанное до старта сессии — первым: с начала записи (повтор), потом остальное.
        replay.transferTo(waiting)
        carry.transferTo(waiting)
        carryDropped = false
        // Вошедшее до старта сессии — такой же её звук, как и поданное после:
        // отказ языком вернёт повтору запись с начала, а не с середины.
        waiting.copyTo(current.fed, REPLAY_LIMIT)
    }

    /** Труба полна с прошлого вызова: распознаватель отстаёт (лог — один раз за отставание). */
    private var behind = false

    fun write(pcm: ByteArray, now: Long): Outcome {
        val current = session
        if (current == null) {
            if (accepting) {
                carry.add(pcm)
                carryDropped = carryDropped or carry.trimTo(CARRY_LIMIT)
            }
            return Outcome(State.IDLE, 0)
        }
        if (!ended) {
            waiting.add(pcm)
            waiting.trimTo(WAITING_LIMIT)
            // Первые секунды записи — с запасом: повтор после отказа языка получит её с начала.
            if (current.fed.bytes <= REPLAY_LIMIT) current.fed.add(pcm)
        }
        return pump(now)
    }

    /** Звука больше не будет: трубу закрыть, как только распознаватель заберёт всё. */
    fun end(now: Long) {
        ended = true
        endDeadline = now + END_NS
    }

    fun cancel(restarting: Boolean) {
        detach()
        waiting.clear()
        ended = false
        accepting = restarting
        if (!restarting) {
            carry.clear()
            carryDropped = false
            replay.clear()
            forgetFed(lastSession)
        }
    }

    /** Сессия кончилась сама или отменена: трубу отпустить, звук копится до
     * следующей; конец звука ([ended]) не снимается здесь — его забирает
     * [attach] повтора или [cancel]. Не успевшее в трубу — звуку между сессий:
     * эту трубу закрыл сервис, сказанного в ней он не слышал (отказ языка,
     * закрывший трубу раньше своего ответа, — повтор получит и этот хвост).
     * `true` — распознаватель за весь процесс не взял из трубы ни байта, хотя
     * полная труба ждала его суммарно дольше [STARVED_NS]. */
    fun sessionOver(): Boolean {
        detach()
        waiting.transferTo(carry)
        carryDropped = carryDropped or carry.trimTo(CARRY_LIMIT)
        accepting = true
        return !everRead && unreadFullNs >= STARVED_NS
    }

    /** Сессия [number] отказала языком (см. `VoiceSpeech.retryInDeviceLocale`):
     * звук, ушедший в её трубу, и не успевший в неё возвращаются повтору на языке
     * устройства — он получит запись с начала, а не с места отказа. Отказ
     * приходит и на уже отпущенную сессию (сервис закрыл свой конец раньше), поэтому
     * ищется и среди кончившихся; живую отпускает здесь. Прочитанного нет целиком
     * (звука с начала сессии было больше [REPLAY_LIMIT]) или не успевший в трубу
     * хвост между сессиями уцелел не целиком — повтор остаётся без начала:
     * склеивать начало с концом нельзя, середины у нас нет. Поток worker;
     * приходит до старта повтора. */
    fun replayFailed(number: Int) {
        val failed = session?.takeIf { it.number == number } ?: lastSession?.takeIf { it.number == number } ?: return
        val live = failed === session
        val restored = ChunkQueue()
        // Сводка сессии покажет, сколько ждало на момент отказа.
        if (live && failed.pendingAtEnd < 0) failed.pendingAtEnd = waiting.bytes
        // Отказавшую уже отпустили, а не успевшее в неё между сессиями уцелело не
        // целиком (укорачивалось до [CARRY_LIMIT]): начало с этим хвостом не склеить.
        val contiguous = live || !carryDropped
        if (failed.written <= failed.fed.bytes && contiguous) {
            var rest = failed.written
            while (rest > 0 && !failed.fed.isEmpty) {
                val head = failed.fed.first()
                val from = failed.fed.offset
                val count = min(rest, (head.size - from).toLong()).toInt()
                restored.add(if (from == 0 && count == head.size) head else head.copyOfRange(from, from + count))
                failed.fed.consume(count)
                rest -= count
            }
            // Не успело в трубу — следом за прочитанным.
            if (live) waiting.transferTo(restored)
        } else {
            Log.i(LOG_TAG, "voice: recognizer locale retry without the start: ${failed.written} B went into the pipe, ${failed.fed.bytes} B kept" + if (contiguous) "" else ", the tail between sessions was trimmed")
        }
        failed.fed.clear()
        replay.prepend(restored)
        // Отказавшая сессия кончилась здесь, не на главном потоке: не успевшее в неё
        // и пришедшее до старта повтора копится между сессиями, а не теряется с её очередью.
        if (live) {
            detach()
            waiting.transferTo(carry)
            carryDropped = carryDropped or carry.trimTo(CARRY_LIMIT)
            accepting = true
        }
    }

    /** Звук кончившейся сессии больше не нужен: повтора не будет ([attach], `cancel`
     * приходят после [replayFailed], если он был). */
    private fun forgetFed(finished: Session?) {
        finished?.fed?.clear()
    }

    /** Учитываем сессию в правиле «не читает» (см. [STARVED_NS]): читавший —
     * правило больше не действует; не читавший — прибавляем, сколько полная
     * труба его ждала. */
    private fun account(current: Session) {
        if (current.consumed) {
            everRead = true
        } else if (current.fullSince != 0L) {
            unreadFullNs += SystemClock.elapsedRealtimeNanos() - current.fullSince
        }
    }

    private fun detach() {
        val current = session
        session = null
        stalledSince = 0
        if (current == null) return
        closeQuietly(current.write)
        current.endedAt = SystemClock.elapsedRealtimeNanos()
        if (!current.accounted) {
            account(current)
            current.accounted = true
        }
        if (current.pendingAtEnd < 0) current.pendingAtEnd = waiting.bytes
        lastSession = current
    }

    fun pump(now: Long): Outcome {
        val current = session ?: return Outcome(State.IDLE, 0)
        try {
            while (!waiting.isEmpty) {
                val head = waiting.first()
                val count = Os.write(current.write.fileDescriptor, head, waiting.offset, head.size - waiting.offset)
                if (count <= 0) { // порция непуста: ноль байт — только как полная труба
                    markFull(current, now)
                    break
                }
                // После полной трубы место освободил только читатель.
                if (current.full) current.taken = true
                waiting.consume(count)
                current.written += count
            }
        } catch (e: ErrnoException) {
            if (e.errno != OsConstants.EAGAIN) {
                // Свой конец закрыт: сессии больше нет, звук копится до перезапуска.
                Log.w(LOG_TAG, "voice: recognizer pipe write failed: errno ${e.errno}, read ${current.consumed}")
                sessionOver()
                return Outcome(if (current.consumed) State.DEAD else State.CLOSED, current.number)
            }
            // Полна: распознаватель отстаёт.
            markFull(current, now)
        }
        proveReading(current, now)
        if (waiting.isEmpty) {
            stalledSince = 0
            behind = false
            if (ended) {
                current.closed = true
                detach()
                return Outcome(State.IDLE, current.number)
            }
            return Outcome(State.FLOWING, current.number)
        }
        if (stalledSince == 0L) stalledSince = now
        if (!behind) {
            behind = true
            Log.i(LOG_TAG, "voice: recognizer is behind, audio waits in the bridge")
        }
        // Конец объявлен, а распознаватель не всё забрал: закрываем как есть —
        // сказанное он слышало.
        if (ended && now >= endDeadline) {
            detach()
            waiting.clear()
            return Outcome(State.IDLE, current.number)
        }
        if (now - stalledSince < (if (current.consumed) STALL_NS else COLD_START_NS)) return Outcome(State.BACKED_UP, current.number)
        Log.w(LOG_TAG, "voice: recognizer stopped reading the pipe: waiting ${waiting.bytes} bytes, read ${current.consumed}")
        detach()
        waiting.clear()
        accepting = true
        ended = false
        return Outcome(if (current.consumed) State.STALLED else State.UNSUPPORTED, current.number)
    }

    /** Труба впервые стала полной — с этого момента считаем, сколько распознаватель её не читает. */
    private fun markFull(current: Session, now: Long) {
        if (!current.full) current.fullSince = now
        current.full = true
    }

    /** Доказательство чтения — одно на сессию: строка в журнал ([onReading]). */
    private fun proveReading(current: Session, now: Long) {
        if (current.readSince != 0L || !current.consumed) return
        current.readSince = now
        everRead = true
        onReading(current.number, (now - current.startedAt) / 1_000_000)
    }

    private fun closeQuietly(write: ParcelFileDescriptor) {
        try {
            write.close()
        } catch (e: IOException) {
            Log.w(LOG_TAG, "voice: pipe write end not closed", e)
        }
    }

    private companion object {
        /** Полная труба столько времени после того, как распознаватель уже читал, —
         * сессия умерла без ответа. */
        const val STALL_NS = 5_000_000_000L

        /** Полная труба не опустошается столько времени — распознаватель слушать
         * трубу не умеет. Он и стартует не мгновенно: на эмуляторе (API 36) холодная
         * инициализация SODA заняла 9 с, и всё это время трубу никто не читал. */
        const val COLD_START_NS = 20_000_000_000L

        /** После конца звука ждём трубу не дольше: последние слова распознаватель уже слышал. */
        const val END_NS = 1_000_000_000L

        /** Между сессиями копим до 1,5 с (как iOS): первый слог после перезапуска не теряется. */
        const val CARRY_LIMIT = VoiceSpeech.ASR_SAMPLE_RATE * 2L * 3 / 2

        /** Столько звука с начала сессии держим для повтора после отказа языка
         * ([replayFailed]): сервис отвечает «язык недоступен» сразу после
         * готовности — холодный через 0,4 с. Сюда же входит звук, принесённый
         * повтору и между сессиями, так что с отказом позже повтор остаётся без
         * начала (см. [replayFailed]). */
        const val REPLAY_LIMIT = VoiceSpeech.ASR_SAMPLE_RATE * 2L * 3

        /** В сессии трубе дают отстать не больше чем на 20 с — на старт распознавателя:
         * сказанное до его первого чтения копится целиком. Дальше старое выбрасывается,
         * файл пишется дальше. */
        const val WAITING_LIMIT = VoiceSpeech.ASR_SAMPLE_RATE * 2L * 20

        /** Полная труба ждала распознавателя суммарно столько за процесс (сессии,
         * где он не читал, складываются), и ни в одной он не взял ни байта — он
         * трубу не читает, устройство переходит к плагину (см. `VoiceSpeech`).
         * Одной записи не хватит: предел [COLD_START_NS] — 20 с — короткая запись
         * не наберёт, и «слушаю, а текста нет» остаётся навсегда (0.0.717 на
         * телефоне). Холодный старт сервиса (на эмуляторе — 9 с) в предел не попадает. */
        const val STARVED_NS = 12_000_000_000L

        /** Верхняя граница объёма трубы (`pipe-max-size` по умолчанию): не вышло
         * измерить — считаем её: доказательство «вошло больше объёма» тогда лишь
         * сработает позже, но не ошибётся. */
        const val MAX_PIPE_BYTES = 1 shl 20

        @Volatile
        private var measuredCapacity = 0

        /** Объём трубы в байтах: меряем один раз на процесс пустой трубой — по
         * умолчанию 64 КБ, но страница бывает 16 КБ, тогда 256 КБ. */
        val pipeCapacity: Int
            get() {
                val measured = measuredCapacity
                if (measured > 0) return measured
                return measurePipeCapacity().also { measuredCapacity = it }
            }

        private fun measurePipeCapacity(): Int {
            // Сессии — только с API 33 (см. `VoiceSpeech.startRecognition`), ниже объём не нужен.
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return MAX_PIPE_BYTES
            return try {
                val (read, write) = ParcelFileDescriptor.createPipe()
                try {
                    nonBlocking(write)
                    val buffer = ByteArray(65536)
                    var total = 0L
                    while (total < MAX_PIPE_BYTES) {
                        val count = try {
                            Os.write(write.fileDescriptor, buffer, 0, buffer.size)
                        } catch (e: ErrnoException) {
                            if (e.errno != OsConstants.EAGAIN) throw e
                            0
                        }
                        if (count <= 0) break
                        total += count
                    }
                    total.toInt()
                } finally {
                    read.close()
                    write.close()
                }
            } catch (e: Exception) {
                MAX_PIPE_BYTES
            }
        }
    }
}

/** Очередь байтов порциями: кодировщик и труба забирают из головы, частями. */
private class ChunkQueue {
    private val chunks = ArrayDeque<ByteArray>()
    var offset = 0
        private set
    var bytes = 0L
        private set

    val isEmpty: Boolean get() = chunks.isEmpty()

    fun first(): ByteArray = chunks.first()

    fun add(chunk: ByteArray) {
        if (chunk.isEmpty()) return
        chunks.addLast(chunk)
        bytes += chunk.size
    }

    /** Из головы взято [count] байтов (не больше остатка первой порции). */
    fun consume(count: Int) {
        offset += count
        bytes -= count
        if (offset == chunks.first().size) {
            chunks.removeFirst()
            offset = 0
        }
    }

    /** Не длиннее [limit] байтов: старое выбрасывается целыми порциями. `true` —
     * что-то выброшено (звук уже не непрерывен с тем, что был раньше). */
    fun trimTo(limit: Long): Boolean {
        var dropped = false
        while (bytes > limit && chunks.size > 1) {
            bytes -= chunks.removeFirst().size - offset
            offset = 0
            dropped = true
        }
        return dropped
    }

    /** Начатую порцию делает целым остатком; [bytes] не меняется — взятая часть
     * уже вычтена ([consume]). */
    private fun normalizeHead() {
        if (offset == 0) return
        val head = chunks.removeFirst()
        chunks.addFirst(head.copyOfRange(offset, head.size))
        offset = 0
    }

    /** Все порции переносит в конец [other]; начатую — остатком. */
    fun transferTo(other: ChunkQueue) {
        normalizeHead()
        other.chunks.addAll(chunks)
        other.bytes += bytes
        clear()
    }

    /** Порции [other] — впереди этих (они старше); [other] опустевает. */
    fun prepend(other: ChunkQueue) {
        normalizeHead()
        other.normalizeHead()
        while (!other.chunks.isEmpty()) {
            chunks.addFirst(other.chunks.removeLast())
        }
        bytes += other.bytes
        other.clear()
    }

    /** Те же порции — в конец [other], с начала и пока та не переросла [limit]
     * (последняя порция может перевалить); эта очередь не меняется. */
    fun copyTo(other: ChunkQueue, limit: Long) {
        var skip = offset
        for (chunk in chunks) {
            if (other.bytes >= limit) break
            other.add(if (skip == 0) chunk else chunk.copyOfRange(skip, chunk.size))
            skip = 0
        }
    }

    fun clear() {
        chunks.clear()
        offset = 0
        bytes = 0
    }
}
