package net.iperon.messenger

import kotlin.math.PI
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Звук записи — распознавателю в его собственном формате (план 29, Android):
 * 16 кГц моно PCM16 — документированное значение `EXTRA_AUDIO_SOURCE_SAMPLING_RATE`
 * по умолчанию. Его понимает любой распознаватель, и тот, что частоту из интента
 * честно учитывает (эмулятор API 36), и тот, что её игнорирует и всегда ждёт
 * 16 кГц: звук 44,1 кГц, прочитанный как 16 кГц, — речь в 2,75 раза медленнее,
 * распознаватель слышит шум и молчит — без ошибки и без результата (0.0.717 на
 * Pixel 9). Файл голосового остаётся в частоте записи — здесь только ветка
 * распознавателя.
 *
 * Полифазный КИХ (окно Кайзера, ~80 дБ): 64 отвода на фазу — полоса до
 * ~6,3 кГц без завала, от ~9,8 кГц — подавление, алиасинг в слышимую полосу
 * не попадает. Потоковая обработка порций произвольной длины; история между
 * порциями — 63 отсчёта, так что граница порций не слышна.
 *
 * Один поток (см. `VoiceSpeech`).
 */
internal class PcmResampler(fromRate: Int, toRate: Int) {
    private val up: Int
    private val down: Int
    private val tapsPerPhase: Int
    private val coefficients: DoubleArray
    private val history: ShortArray

    /** Принято и выдано отсчётов с начала потока (индексы — глобальные). */
    private var inputCount = 0L
    private var outputCount = 0L

    /** Последний байт нечётной порции — ждёт пары. */
    private var pendingByte = -1

    /** Та же частота — порции проходят как есть. */
    val identity: Boolean = fromRate == toRate

    init {
        require(fromRate > 0 && toRate > 0) { "sample rates must be positive: $fromRate → $toRate" }
        val divisor = gcd(fromRate, toRate)
        up = toRate / divisor
        down = fromRate / divisor
        tapsPerPhase = TAPS_PER_PHASE
        coefficients = designLowPass(fromRate, toRate, up)
        history = ShortArray(tapsPerPhase - 1)
    }

    /** Порция PCM16 моно (little-endian) в частоте записи → та же в частоте
     * распознавателя. Пустая порция даёт пустую. */
    fun feed(pcm: ByteArray): ByteArray {
        if (identity) return pcm
        var input = pcm
        if (pendingByte >= 0) {
            if (pcm.isEmpty()) return pcm
            input = ByteArray(pcm.size + 1)
            input[0] = pendingByte.toByte()
            System.arraycopy(pcm, 0, input, 1, pcm.size)
            pendingByte = -1
        }
        if (input.size % 2 == 1) {
            pendingByte = input[input.size - 1].toInt() and 0xFF
            input = input.copyOf(input.size - 1)
        }
        val samples = input.size / 2
        if (samples == 0) return EMPTY

        // История и новая порция — одним кадром: кадр[j] — глобальный отсчёт
        // j − (taps − 1) + inputCount.
        val frame = ShortArray(tapsPerPhase - 1 + samples)
        System.arraycopy(history, 0, frame, 0, tapsPerPhase - 1)
        for (i in 0 until samples) {
            frame[tapsPerPhase - 1 + i] = ((input[2 * i].toInt() and 0xFF) or (input[2 * i + 1].toInt() shl 8)).toShort()
        }
        // Выход n опирается на глобальный отсчёт n·down / up: последний возможный
        // выход — тот, чей отсчёт не дальше последнего отсчёта кадра.
        val last = ((inputCount + samples) * up - 1) / down
        val count = (last - outputCount + 1).toInt().coerceAtLeast(0)
        val out = ByteArray(count * 2)
        val frameOffset = tapsPerPhase - 1 - inputCount
        var index = 0
        for (n in outputCount..last) {
            val position = n * down
            val phase = (position % up).toInt()
            val base = position / up
            var sum = 0.0
            var tap = phase
            var sample = base + frameOffset
            for (k in 0 until tapsPerPhase) {
                if (sample >= 0) sum += coefficients[tap] * frame[sample.toInt()].toDouble()
                tap += up
                sample--
            }
            val value = sum.roundToInt().coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt())
            out[index++] = (value and 0xFF).toByte()
            out[index++] = ((value shr 8) and 0xFF).toByte()
        }
        outputCount = last + 1
        inputCount += samples
        val kept = minOf(tapsPerPhase - 1, frame.size)
        System.arraycopy(frame, frame.size - kept, history, tapsPerPhase - 1 - kept, kept)
        return out
    }

    private fun gcd(a: Int, b: Int): Int {
        var x = a
        var y = b
        while (y != 0) {
            val next = x % y
            x = y
            y = next
        }
        return x
    }

    private companion object {
        /** Отводов на фазу: полоса задержки и арифметика — копейки, качество —
         * с запасом для распознавания. */
        const val TAPS_PER_PHASE = 64

        /** Окно Кайзера при β = 8: подавление ~80 дБ. */
        const val KAISER_BETA = 8.0

        val EMPTY = ByteArray(0)

        /** Низкочастотный фильтр в передискретизированной области (частота · up):
         * срез — половина меньшей из частот (в периодах на отсчёт — минимальная
         * частота, делённая на частоту · up), усиление на постоянном токе — up
         * (нули между отсчётами съедают ровно up). */
        fun designLowPass(fromRate: Int, toRate: Int, up: Int): DoubleArray {
            val length = TAPS_PER_PHASE * up
            val cutoff = minOf(fromRate, toRate) / (up.toDouble() * fromRate)
            val center = (length - 1) / 2.0
            val windowScale = bessel0(KAISER_BETA)
            val coefficients = DoubleArray(length)
            for (i in 0 until length) {
                val x = (i - center) * cutoff
                val sinc = if (x == 0.0) 1.0 else sin(PI * x) / (PI * x)
                val t = (i - center) / center
                coefficients[i] = up * cutoff * sinc * bessel0(KAISER_BETA * sqrt(1 - t * t)) / windowScale
            }
            return coefficients
        }

        /** Модифицированная функция Бесселя первого рода нулевого порядка. */
        fun bessel0(x: Double): Double {
            var sum = 1.0
            var term = 1.0
            val half = x / 2
            for (k in 1 until 60) {
                term *= (half * half) / (k * k)
                sum += term
                if (term < 1e-18 * sum) break
            }
            return sum
        }
    }
}
