package net.iperon.messenger

import android.app.Application
import android.util.Log
import com.vk.id.VKID
import com.vk.id.common.InternalVKIDApi
import com.vk.id.groupsubscription.GroupSubscriptionLimit

/// [Application] процесса: поднимает VK ID до любой Activity.
///
/// Плагин `vkid_flutter_sdk` вызывает `VKID.init` в `onAttachedToEngine` — когда
/// уже поднялся Flutter-движок. А экран авторизации SDK
/// (`com.vk.id.internal.auth.AuthActivity`) поднимается в свежем процессе и без
/// нас: пользователь ушёл в приложение VK или браузер, система убила процесс, а
/// возврат приходит прямо в эту Activity — раньше `MainActivity` и движка.
/// `AuthActivity.onCreate` берёт `VKID.instance` и падал с
/// `IllegalStateException: VKID is not initialized` (Crashlytics, 0.0.724).
///
/// Сам результат входа в свежем процессе SDK не доставит: слушатель
/// `AuthEventBridge` живёт в памяти того процесса, что начал вход. Войти
/// придётся заново — но уже без падения.
///
/// Повторный `init` SDK не допускает (второй конструирует ещё один инстанс и
/// бросает `IllegalStateException`), поэтому плагин при подключении движка
/// спрашивает инстанс и инициализирует SDK, только если его ещё нет
/// ([com.vk.vkid.flutter.vkid_flutter_sdk.VkidFlutterSdkPlugin]).
@OptIn(InternalVKIDApi::class)
class IperonApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // Те же аргументы, что в VkidFlutterSdkPlugin.onAttachedToEngine. Сбой
        // SDK не должен мешать старту процесса: плагин повторит init при
        // подключении движка.
        runCatching {
            VKID.init(
                context = applicationContext,
                isFlutter = true,
                groupSubscriptionLimit = GroupSubscriptionLimit(),
                captchaRedirectUri = null,
                forceError14 = false,
                forceHitmanChallenge = false,
            )
        }.onFailure { Log.w(LOG_TAG, "vk id: init at process start failed", it) }
    }

    private companion object {
        const val LOG_TAG = "IperonApp"
    }
}
