package net.iperon.messenger

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Демонстрация экрана в звонке (план 27): foreground-сервис типа `mediaProjection`.
 * Захват ведёт flutter_webrtc (`MediaProjection.createVirtualDisplay`), но
 * Android 10+ требует, чтобы к этому моменту в приложении уже работал такой
 * сервис, а Android 14+ — ещё согласие пользователя ДО его запуска (его
 * запрашивает Dart через `Helper.requestCapturePermission`). Сам сервис ничего
 * не захватывает: держит уведомление с кнопкой «Прекратить».
 *
 * Канал `net.iperon.messenger/screen_share` (lib/calls.dart `_screenShareChannel`):
 *  - `start` → true, когда сервис вышел на передний план; false — система не
 *    позволила (нет согласия на трансляцию, запуск из фона, лимит сервисов);
 *  - `stop` → null;
 *  - событие `stopped` — нажали «Прекратить» в уведомлении. Публикацию дорожки
 *    снимает Dart и затем останавливает сервис сам: сервис останавливаем только
 *    после снятия, иначе система погасит и саму трансляцию. Не ответил за
 *    [STOP_FALLBACK_MS] (движка нет) — останавливаемся сами.
 */
class ScreenShareService : Service() {
    private val mainHandler = Handler(Looper.getMainLooper())

    // Кнопка уведомления нажата — ждём `stop` от Dart, на всякий случай погасив сервис с задержкой.
    private var stopRequested = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        NotificationChannels.ensure(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            if (!stopRequested) {
                stopRequested = true
                mainHandler.postDelayed({ stopSelf() }, STOP_FALLBACK_MS)
                if (!notifyStopped()) stopSelf()
            }
            return START_NOT_STICKY
        }
        // Запустили снова, пока ждём `stop` после кнопки уведомления: отмена погашения.
        mainHandler.removeCallbacksAndMessages(null)
        stopRequested = false
        try {
            ServiceCompat.startForeground(this, NOTIFICATION_ID, buildNotification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
            resolveStarters(true)
        } catch (_: Exception) {
            // Android 14+: сервис такого типа нельзя поднять без согласия на
            // трансляцию или из фона. Dart начинает захват только после `true`.
            resolveStarters(false)
            stopSelf()
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        mainHandler.removeCallbacksAndMessages(null)
        resolveStarters(false)
        instance = null
        super.onDestroy()
    }

    private fun buildNotification(): Notification {
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        // Тап по уведомлению — вернуться в приложение (экран звонка под ним).
        val contentIntent = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 0, it, flags)
        }
        val stopIntent = Intent(this, ScreenShareService::class.java).setAction(ACTION_STOP)
        val stopPendingIntent = PendingIntent.getService(this, REQUEST_STOP, stopIntent, flags)
        return NotificationCompat.Builder(this, NotificationChannels.SCREEN_SHARE)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(getString(R.string.screen_share_title))
            .setContentText(getString(R.string.screen_share_text))
            .setOngoing(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            // В тексте нет ничего личного — видно и на заблокированном экране.
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(contentIntent)
            .addAction(0, getString(R.string.screen_share_stop), stopPendingIntent)
            .build()
    }

    companion object {
        private const val NOTIFICATION_ID = 1001
        private const val REQUEST_STOP = 1002
        private const val ACTION_STOP = "net.iperon.messenger.action.STOP_SCREEN_SHARE"
        private const val STOP_FALLBACK_MS = 3000L
        private const val CHANNEL = "net.iperon.messenger/screen_share"

        /// Привязка движка (MainActivity): принимает `start`/`stop`, шлёт `stopped`.
        private var channel: MethodChannel? = null

        /// Ответы ждут стартующие `start`-вызовы; снимаются из [onStartCommand].
        private val starters = mutableSetOf<(Boolean) -> Unit>()

        /// Живой сервис; между «Прекратить» из уведомления и `stop` от Dart он ещё жив, но вот-вот закончится.
        private var instance: ScreenShareService? = null

        fun attach(context: Context, messenger: BinaryMessenger) {
            channel?.setMethodCallHandler(null)
            channel = MethodChannel(messenger, CHANNEL).also { it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> start(context) { result.success(it) }
                    "stop" -> {
                        stop(context)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } }
        }

        /// Запускает сервис; [onResult] — вышел ли он на передний план.
        private fun start(context: Context, onResult: (Boolean) -> Unit) {
            val running = instance
            if (running != null && !running.stopRequested) {
                onResult(true)
                return
            }
            starters.add(onResult)
            try {
                ContextCompat.startForegroundService(context, Intent(context, ScreenShareService::class.java))
            } catch (_: Exception) {
                starters.remove(onResult)
                onResult(false)
            }
        }

        /// Останавливает сервис (после снятия публикации — см. шапку файла).
        fun stop(context: Context) {
            context.stopService(Intent(context, ScreenShareService::class.java))
        }

        /// Снимает ответы со всех ждущих `start`.
        private fun resolveStarters(started: Boolean) {
            val waiting = starters.toList()
            starters.clear()
            waiting.forEach { it(started) }
        }

        /// Сообщает Dart о кнопке «Прекратить»; `false` — движок не привязан.
        private fun notifyStopped(): Boolean {
            val attached = channel ?: return false
            attached.invokeMethod("stopped", null)
            return true
        }
    }
}
