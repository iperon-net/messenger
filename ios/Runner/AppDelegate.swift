import Flutter
import UIKit
import PushKit
import CallKit
import Contacts
import AVFoundation
import AVKit
import MediaPlayer
import UserNotifications
import flutter_callkit_incoming

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, PKPushRegistryDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    excludeAppDataFromBackup()

    // PushKit: регистрируем приём VoIP-пушей. VoIP-токен ≠ FCM/APNs-токену для
    // уведомлений; он приходит в pushRegistry(_:didUpdate:...) и уезжает на сервер
    // через flutter_callkit_incoming (setDevicePushTokenVoIP шлёт Dart-событие,
    // которое ловит CallPush → PushManager.registerVoipToken). См. фазу 4,
    // docs/plans/melodic-beaming-elephant.md.
    let voipRegistry = PKPushRegistry(queue: DispatchQueue.main)
    voipRegistry.delegate = self
    voipRegistry.desiredPushTypes = [.voIP]

    // Делегат уведомлений — сам AppDelegate (до super: тап, открывший
    // приложение, приходит сразу после запуска). Свои зашифрованные пуши решаем
    // здесь (PushBridge), остальные FlutterAppDelegate передаёт плагинам —
    // firebase_messaging видит, что делегат FlutterAppLifeCycleProvider, и не
    // подменяет его.
    UNUserNotificationCenter.current().delegate = self

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Канал уведомлений: ключ расшифровки для NSE, флаг код-пароля, тапы. См.
    // PushBridge и lib/push.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonPush")?.messenger() {
      PushBridge.shared.attach(messenger: messenger)
    }

    // Сжатие видео перед отправкой в чат. См. VideoCompressor и
    // lib/chats/video_prepare.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonVideo")?.messenger() {
      VideoCompressor.shared.attach(messenger: messenger)
    }

    // Файлы и медиа чата: открыть (Quick Look), копировать в буфер обмена,
    // сохранить в «Фото» / «Файлы». См. MediaFiles и lib/chats/media_files.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonFiles")?.messenger() {
      MediaFiles.shared.attach(messenger: messenger)
    }

    // Голосовое сразу с текстом: файл голосового и распознаватель Apple из
    // одного потока записи. См. VoiceSpeech и lib/chats/voice_capture_bridge.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonVoiceSpeech")?.messenger() {
      VoiceSpeech.shared.attach(messenger: messenger)
    }

    // Класс производительности: память, ядра, режим энергосбережения. См.
    // DevicePerformanceBridge и lib/device_performance.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonDevicePerformance")?.messenger() {
      DevicePerformanceBridge.shared.attach(messenger: messenger)
    }

    // Откуда установлено приложение (TestFlight / App Store) — обновление через
    // тот же канал. См. AppUpdateBridge и lib/components/app_update/app_update_common.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonAppUpdate")?.messenger() {
      AppUpdateBridge.attach(messenger: messenger)
    }

    // PlatformView системного пикера аудио-маршрутов (AVRoutePickerView) для
    // экрана звонка — «полный» выбор выхода на iOS (iPhone/Speaker/BT/CarPlay/
    // AirPlay). См. RoutePickerViewFactory и lib/components/calls/route_picker_button.dart.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IperonRoutePicker") {
      registrar.register(
        RoutePickerViewFactory(messenger: registrar.messenger()),
        withId: "net.iperon.messenger/route_picker"
      )
    }

    // iOS Picture-in-Picture видеозвонка: мини-окно с видео собеседника при
    // сворачивании приложения. Канал net.iperon.messenger/call_pip_ios, драйвится
    // из lib/call_pip_ios.dart. См. CallPipController.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonCallPip")?.messenger() {
      CallPipController.shared().register(with: messenger)
    }

    // Канал явной активации AVAudioSession на пути без CallKit
    // (externalCallSystem: исходящий/foreground) — LiveKit сессию сам не
    // активирует. Смену маршрута на динамик/разговорный делает Dart через
    // LiveKit `AudioManager.setSpeakerOutputPreferred` (в externalCallSystem он
    // меняет режим videoChat/voiceChat через движок, не активируя сессию заново),
    // а НЕ здесь. См. lib/calls.dart toggleSpeaker.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonCallAudio")?.messenger() {
      let channel = FlutterMethodChannel(name: "net.iperon.messenger/call_audio", binaryMessenger: messenger)
      channel.setMethodCallHandler { call, result in
        let session = AVAudioSession.sharedInstance()
        switch call.method {
        // Явная активация AVAudioSession для исходящего/foreground-звонка без
        // CallKit (LiveKit в externalCallSystem не активирует сессию сам). Категория
        // playAndRecord + режим voiceChat (по умолчанию разговорный динамик), с
        // Bluetooth-гарнитурами. См. lib/calls.dart _configureIosAudioForCall.
        case "activateSession":
          do {
            try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.allowBluetooth, .allowBluetoothA2DP])
            try session.setActive(true)
            result(nil)
          } catch {
            result(FlutterError(code: "audio_session", message: error.localizedDescription, details: nil))
          }
        case "deactivateSession":
          do {
            try session.setActive(false, options: [.notifyOthersOnDeactivation])
            result(nil)
          } catch {
            result(FlutterError(code: "audio_session", message: error.localizedDescription, details: nil))
          }
        // Now Playing: заполняем метаданные текущего «воспроизведения» (имя
        // собеседника + аватар) через MPNowPlayingInfoCenter. iOS показывает их
        // в шапке системного пикера аудио-маршрутов (AVRoutePickerView) — вместо
        // дефолтного «Нет аудио» будет имя контакта. Очищается в clearNowPlaying
        // при завершении звонка. Аргументы: title:String, subtitle:String?,
        // artwork:Uint8List? (байты аватара). См. lib/calls.dart setIosNowPlaying.
        case "setNowPlaying":
          let args = call.arguments as? [String: Any]
          let title = (args?["title"] as? String) ?? ""
          var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            // Помечаем как «живой поток» — у звонка нет длительности/позиции, иначе
            // iOS рисует шкалу прогресса на 0:00.
            MPNowPlayingInfoPropertyIsLiveStream: true,
          ]
          if let subtitle = args?["subtitle"] as? String, !subtitle.isEmpty {
            info[MPMediaItemPropertyArtist] = subtitle
          }
          if let data = (args?["artwork"] as? FlutterStandardTypedData)?.data,
             let image = UIImage(data: data) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
          }
          MPNowPlayingInfoCenter.default().nowPlayingInfo = info
          result(nil)
        case "clearNowPlaying":
          MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
          result(nil)
        // Снимок AVAudioSession для диагностики звука звонка (только чтение):
        // категория/режим/опции, частота, входы и выходы маршрута, громкости. По
        // логу видно, ушла ли сессия в не тот режим и куда реально идёт звук.
        // См. lib/call_audio_diagnostics.dart.
        case "sessionState":
          result(AudioSessionSnapshot.current())
        // Сигнал удержания (план 26): короткий тон для собеседника, пока наш
        // абонент на другой линии (lib/calls.dart _playHoldTone). Играет в
        // текущую аудиосессию звонка — категорию, маршрут и активацию не трогает.
        // Возвращает true, когда звук пошёл.
        case "playHoldTone":
          result(HoldTonePlayer.shared.play())
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    // iOS: отслеживание активного аудио-выхода звонка для иконки/подписи кнопки
    // «Вывод звука» на экране звонка. Маршрут ВЫБИРАЕТ системный AVRoutePickerView;
    // здесь мы только ЧИТАЕМ текущий выход из AVAudioSession.currentRoute и шлём
    // его смену (routeChangeNotification). См. lib/audio_routes.dart и
    // lib/components/calls/route_picker_button.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonAudioRouteIos")?.messenger() {
      let method = FlutterMethodChannel(name: "net.iperon.messenger/audio_route_ios", binaryMessenger: messenger)
      method.setMethodCallHandler { call, result in
        switch call.method {
        case "current":
          result(AudioRouteMonitor.currentRouteType())
        default:
          result(FlutterMethodNotImplemented)
        }
      }
      let events = FlutterEventChannel(name: "net.iperon.messenger/audio_route_ios_events", binaryMessenger: messenger)
      events.setStreamHandler(AudioRouteMonitor.shared)
    }

    // Датчик приближения на аудиозвонке: у уха экран гаснет. Dart говорит,
    // что такой звонок идёт; включаем, только пока звук в разговорном динамике.
    // См. CallProximity ниже и lib/call_proximity.dart.
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonCallProximity")?.messenger() {
      let channel = FlutterMethodChannel(name: "net.iperon.messenger/call_proximity", binaryMessenger: messenger)
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "set":
          let enabled = ((call.arguments as? [String: Any])?["enabled"] as? Bool) ?? false
          CallProximity.shared.setWanted(enabled)
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    // iOS: детект «телефон занят ДРУГИМ звонком» — сотовым (GSM/VoLTE) или чужим
    // VoIP-приложением через CallKit. Занятость СВОИМ in-app-звонком Dart знает и
    // без этого (Calls._hasActiveCall). Читаем CXCallObserver.calls по запросу;
    // свои CallKit-звонки (UUID = callId) исключаем через аргумент exclude. См.
    // lib/calls.dart (_systemBusyByOtherCall): используется в _onRing (ответить
    // «занято») и в startCall (заблокировать исходящий).
    if let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "IperonSystemCall")?.messenger() {
      // Трогаем синглтон заранее, чтобы CXCallObserver начал отслеживать звонки
      // ещё до первого запроса (Apple: наблюдатель нужно удерживать в памяти).
      _ = SystemCallMonitor.shared
      let channel = FlutterMethodChannel(name: "net.iperon.messenger/system_call", binaryMessenger: messenger)
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "hasActiveExternalCall":
          let args = call.arguments as? [String: Any]
          let exclude = (args?["exclude"] as? [String])?.map { $0.lowercased() } ?? []
          result(SystemCallMonitor.shared.hasActiveExternalCall(excluding: Set(exclude)))
        // Опрос удержания во время нашего звонка (lib/calls.dart _checkHold).
        case "isOnOtherCall":
          let args = call.arguments as? [String: Any]
          let exclude = (args?["exclude"] as? [String])?.map { $0.lowercased() } ?? []
          let includeRinging = args?["includeRinging"] as? Bool ?? true
          result(SystemCallMonitor.shared.isOnOtherCall(excluding: Set(exclude), includeRinging: includeRinging))
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  // MARK: - Уведомления (UNUserNotificationCenterDelegate)

  /// Тихий background-пуш (READ_HISTORY / MESSAGE_DELETED) — снимаем показанные
  /// уведомления нативно (PushBridge.handleSilent), не будя Dart. Прочие —
  /// плагинам (firebase_messaging), как раньше.
  override func application(
    _ application: UIApplication,
    didReceiveRemoteNotification userInfo: [AnyHashable: Any],
    fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
  ) {
    if PushBridge.handleSilent(userInfo, completion: { completionHandler(.noData) }) {
      return
    }
    super.application(application, didReceiveRemoteNotification: userInfo, fetchCompletionHandler: completionHandler)
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    let userInfo = notification.request.content.userInfo
    guard PushBridge.isEncrypted(userInfo) else {
      // Наши пуши идут напрямую в APNs, без FCM (нет gcm.message_id).
      // firebase_messaging 17 в willPresent отвечает только на FCM-пуши — без
      // ответа незашифрованный пуш (тестовый «обычный») в foreground не
      // показывается. Отвечаем сами, как отвечал плагин до 17
      // (setForegroundNotificationPresentationOptions в push.dart).
      if notification.request.trigger is UNPushNotificationTrigger, userInfo["gcm.message_id"] == nil {
        completionHandler([.banner, .list, .badge, .sound])
        return
      }
      super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: completionHandler)
      return
    }
    completionHandler(PushBridge.foregroundOptions(userInfo))
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let userInfo = response.notification.request.content.userInfo
    guard PushBridge.isEncrypted(userInfo) else {
      // Как в willPresent: тап по нашему незашифрованному APNs-пушу плагин 17
      // не подтверждает — подтверждаем сами (обрабатывать в нём нечего).
      if response.notification.request.trigger is UNPushNotificationTrigger, userInfo["gcm.message_id"] == nil {
        completionHandler()
        return
      }
      super.userNotificationCenter(center, didReceive: response, withCompletionHandler: completionHandler)
      return
    }
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
      PushBridge.shared.handleTap(userInfo)
    }
    completionHandler()
  }

  // MARK: - PushKit (VoIP)

  /// Имя контакта из адресной книги по номеру (как в NotificationService). nil —
  /// нет доступа к контактам, номера нет или ошибка.
  static func addressBookName(_ phone: String) -> String? {
    let status = CNContactStore.authorizationStatus(for: .contacts)
    var allowed = status == .authorized
    if #available(iOS 18.0, *) {
      allowed = allowed || status == .limited
    }
    guard allowed else { return nil }

    let predicate = CNContact.predicateForContacts(matching: CNPhoneNumber(stringValue: phone))
    let keys = [CNContactFormatter.descriptorForRequiredKeys(for: .fullName)]
    guard let contact = try? CNContactStore().unifiedContacts(matching: predicate, keysToFetch: keys).first,
          let name = CNContactFormatter.string(from: contact, style: .fullName),
          !name.trimmingCharacters(in: .whitespaces).isEmpty
    else { return nil }
    return name
  }

  /// Новый/обновлённый VoIP-токен. Передаём плагину — он сохранит его и пришлёт
  /// Dart-событие actionDidUpdateDevicePushTokenVoip, откуда токен уходит на
  /// сервер (см. CallPush).
  func pushRegistry(_ registry: PKPushRegistry, didUpdate credentials: PKPushCredentials, for type: PKPushType) {
    guard type == .voIP else { return }
    let token = credentials.token.map { String(format: "%02x", $0) }.joined()
    NSLog("IPERON_CALL voip token updated: \(token.count) chars")
    SwiftFlutterCallkitIncomingPlugin.sharedInstance?.setDevicePushTokenVoIP(token)
  }

  func pushRegistry(_ registry: PKPushRegistry, didInvalidatePushTokenFor type: PKPushType) {
    guard type == .voIP else { return }
    SwiftFlutterCallkitIncomingPlugin.sharedInstance?.setDevicePushTokenVoIP("")
  }

  /// Входящий VoIP-push. Требование Apple (iOS 13+): на КАЖДЫЙ VoIP-push
  /// приложение обязано немедленно отрепортить входящий звонок в CallKit, иначе
  /// система его завершит и перестанет доставлять VoIP-пуши. Поэтому даже на
  /// action=cancel сначала репортим звонок, затем сразу его снимаем.
  func pushRegistry(
    _ registry: PKPushRegistry,
    didReceiveIncomingPushWith payload: PKPushPayload,
    for type: PKPushType,
    completion: @escaping () -> Void
  ) {
    guard type == .voIP else {
      completion()
      return
    }

    // Новый сервер шлёт звонок зашифрованным в `p` (keyId — какому аккаунту
    // звонят); разворачиваем в прежнюю открытую map.
    let dict = CallSignal.legacyData(payload.dictionaryPayload)
    let callId = (dict["callId"] as? String) ?? ""
    let action = (dict["action"] as? String) ?? "incoming"
    let fromUserID = (dict["fromUserID"] as? String) ?? ""
    // Имя звонящего для CallKit-баннера, порядок как во всём приложении:
    // облачный контакт (сервер, nameFromContact) → адресная книга устройства по
    // callerPhone (её на сервере нет) → профиль / телефон (сервер, nameCaller).
    // Пусто — фолбэк на "Iperon".
    var nameCaller = (dict["nameCaller"] as? String) ?? ""
    if (dict["nameFromContact"] as? String) != "true",
       let phone = dict["callerPhone"] as? String, !phone.isEmpty,
       let bookName = Self.addressBookName(phone) {
      nameCaller = bookName
    }
    // video приходит строкой "true"/"false" (map<string,string> у FCM/APNs).
    let isVideo = ((dict["video"] as? String) ?? "false") == "true" || (dict["video"] as? Bool ?? false)
    NSLog("IPERON_CALL voip push received: callId=\(callId) action=\(action) video=\(isVideo)")

    guard !callId.isEmpty else {
      // Всё равно обязаны отрепортить звонок, иначе iOS накажет — репортим
      // «пустой» и сразу завершаем.
      let data = flutter_callkit_incoming.Data(id: UUID().uuidString, nameCaller: "Iperon", handle: "", type: 0)
      // appName → CXProviderConfiguration.localizedName (подпись «Аудиовызов
      // <appName>»). Иначе плагин подставит дефолт "Callkit".
      data.appName = "Iperon"
      data.includesCallsInRecents = false
      SwiftFlutterCallkitIncomingPlugin.sharedInstance?.showCallkitIncoming(data, fromPushKit: true) {
        SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endAllCalls()
        completion()
      }
      return
    }

    // Мультиаккаунт: вызываемый залогинен вторым аккаунтом на телефоне
    // звонящего. Когда он отвечает на другом устройстве, сервер шлёт cancel всем
    // его устройствам — в том числе сюда, с тем же callId, что у нашего
    // исходящего. endCall(callId) оборвал бы исходящий в момент ответа. Такой
    // cancel не про нас: PushKit всё равно требует отрепортить звонок —
    // репортим пустой с новым UUID и сразу снимаем, исходящий не трогаем.
    if action == "cancel" && SystemCallMonitor.shared.isOutgoingCall(callId) {
      NSLog("IPERON_CALL voip cancel ignored: \(callId) is our outgoing call")
      let data = flutter_callkit_incoming.Data(id: UUID().uuidString, nameCaller: "Iperon", handle: "", type: 0)
      data.appName = "Iperon"
      data.includesCallsInRecents = false
      SwiftFlutterCallkitIncomingPlugin.sharedInstance?.showCallkitIncoming(data, fromPushKit: true) {
        SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endCall(data)
        completion()
      }
      return
    }

    // Аккаунтов несколько — на какой звонят (подпись после вида звонка).
    let account = (dict["account"] as? String) ?? ""
    let accountName = (dict["accountName"] as? String) ?? ""
    let kindText = isVideo ? "Видеозвонок" : "Аудиозвонок"
    let data = flutter_callkit_incoming.Data(
      id: callId,
      nameCaller: nameCaller.isEmpty ? "Iperon" : nameCaller,
      handle: accountName.isEmpty ? kindText : kindText + " · " + accountName,
      type: isVideo ? 1 : 0
    )
    data.extra = ["fromUserID": fromUserID, "video": isVideo, "account": account]
    // appName → CXProviderConfiguration.localizedName (подпись «Аудиовызов
    // <appName>»). Иначе плагин подставит дефолт "Callkit".
    data.appName = "Iperon"
    // Удержание разрешено: на входящий сотовый iOS предложит «Удержать и
    // ответить» — наш звонок встаёт на паузу (собеседнику уходит сигнал
    // удержания, см. lib/calls.dart _checkHold) и продолжается после сотового.
    // Без него был только «Завершить и ответить» — наш звонок обрывался.
    data.supportsHolding = true
    data.supportsGrouping = false
    data.supportsUngrouping = false
    // Не добавляем звонки приложения в системный журнал iOS «Недавние»/историю
    // «Телефона» (CXProviderConfiguration.includesCallsInRecents).
    data.includesCallsInRecents = false
    // Авто-снятие входящего как пропущенного через 60с (плагинный дефолт — 30с,
    // короче каллер-таймаута 45с: callee показал бы «пропущен», пока звонящий ещё
    // звонит). Держим чуть больше каллер-таймаута — штатную отмену обычно успевает
    // cancel-пуш. Совпадает с _kIncomingBannerTimeoutMs в lib/call_push.dart.
    data.duration = 60000

    // configureAudioSession = true — на ответе плагин
    // (SwiftFlutterCallkitIncomingPlugin `provider(perform: CXAnswerCallAction)`)
    // ставит категорию `PlayAndRecord` и `setActive(true)`. Это ЕДИНСТВЕННОЕ
    // место, где флаг применяется на cold-start: входящий по VoIP-push репортит
    // натив отсюда, Dart `_incomingParams` в этот путь НЕ попадает. Без активации
    // сессии плагином CallKit не шлёт `provider(didActivate:)`, LiveKit в
    // `externalCallSystem` держит движок выключенным и ждёт его вечно → тишина; а
    // если бы LiveKit был в `automatic` и активировал сам — гонка `startCapture`
    // на неготовой сессии (ошибка -4100). Итог: активацией владеет CallKit
    // (через плагин), движок LiveKit поднимается по `didActivate` →
    // ACTION_CALL_TOGGLE_AUDIO_SESSION → calls.dart `setAudioEngineActive`.
    // См. lib/calls.dart `_configureIosAudioForCall`, lib/call_push.dart.
    data.configureAudioSession = true

    SwiftFlutterCallkitIncomingPlugin.sharedInstance?.showCallkitIncoming(data, fromPushKit: true) {
      if action == "cancel" {
        // Звонок уже отменён звонящим — снимаем только что отрепорченный экран.
        SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endCall(data)
      }
      completion()
    }
  }

  /// Исключает каталоги с данными приложения из резервных копий iCloud/iTunes
  /// через NSURLIsExcludedFromBackupKey. Library/Caches и tmp система и так не
  /// бэкапит, поэтому помечаем только Application Support (зашифрованная БД) и
  /// Documents. Исключение каталога распространяется на всё его содержимое,
  /// включая файлы, созданные позже.
  private func excludeAppDataFromBackup() {
    let fileManager = FileManager.default
    let directories: [FileManager.SearchPathDirectory] = [
      .applicationSupportDirectory,
      .documentDirectory,
    ]
    for directory in directories {
      guard var url = fileManager.urls(for: directory, in: .userDomainMask).first else {
        continue
      }
      // Каталог должен существовать, иначе setResourceValues завершится ошибкой.
      if !fileManager.fileExists(atPath: url.path) {
        try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
      }
      do {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
      } catch {
        NSLog("Failed to exclude \(url.path) from backup: \(error)")
      }
    }
  }
}

/// PlatformView-фабрика системного `AVRoutePickerView` — «полный» выбор
/// аудио-выхода на iOS: одна кнопка, по тапу открывается системный список
/// маршрутов (iPhone / Speaker / Bluetooth / CarPlay / AirPlay) с галочкой на
/// текущем. Apple не даёт приложению программно выбирать произвольный выход, а
/// этот пикер — штатный путь (так делает FaceTime). Работает с активной
/// AVAudioSession звонка (CallKit / наш externalCallSystem), см. lib/calls.dart.
///
/// Регистрируется в [AppDelegate.didInitializeImplicitFlutterEngine] под viewType
/// `net.iperon.messenger/route_picker`. Живёт в этом файле (а не отдельном), т.к.
/// он уже в target Runner — новый .swift пришлось бы вручную прописывать в
/// project.pbxproj. Цвета иконки приходят из Flutter через creationParams
/// (`tint`/`activeTint` — ARGB int), см. route_picker_button.dart.
/// Датчик приближения на аудиозвонке: поднёс к уху — экран гаснет и не
/// нажимается щекой. Включён, только пока звонок идёт ([setWanted] из Dart) и
/// звук в разговорном динамике (`builtInReceiver`): на громкой связи и в
/// гарнитуре телефон у уха не держат. Выход перепроверяется по
/// `routeChangeNotification`.
final class CallProximity: NSObject {
  static let shared = CallProximity()
  private var wanted = false

  func setWanted(_ enabled: Bool) {
    guard wanted != enabled else { return }
    wanted = enabled
    if enabled {
      NotificationCenter.default.addObserver(
        self,
        selector: #selector(routeChanged),
        name: AVAudioSession.routeChangeNotification,
        object: nil
      )
    } else {
      NotificationCenter.default.removeObserver(self, name: AVAudioSession.routeChangeNotification, object: nil)
    }
    update()
  }

  @objc private func routeChanged(_ notification: Notification) {
    DispatchQueue.main.async { [weak self] in self?.update() }
  }

  private func update() {
    let onReceiver = AVAudioSession.sharedInstance().currentRoute.outputs.contains { $0.portType == .builtInReceiver }
    UIDevice.current.isProximityMonitoringEnabled = wanted && onReceiver
  }
}

/// Снимок `AVAudioSession` для диагностики звука звонка (метод `sessionState`
/// канала net.iperon.messenger/call_audio): категория, режим, опции, частота,
/// входы/выходы текущего маршрута, усиление и громкость. Только чтение. См.
/// lib/call_audio_diagnostics.dart.
enum AudioSessionSnapshot {
  static func current() -> [String: Any] {
    let session = AVAudioSession.sharedInstance()
    let route = session.currentRoute
    return [
      "category": session.category.rawValue,
      "mode": session.mode.rawValue,
      "options": optionNames(session.categoryOptions),
      "sampleRate": session.sampleRate,
      "ioBufferMs": session.ioBufferDuration * 1000,
      "inputChannels": session.inputNumberOfChannels,
      "outputChannels": session.outputNumberOfChannels,
      "inputAvailable": session.isInputAvailable,
      "inputGain": session.inputGain,
      "otherAudioPlaying": session.isOtherAudioPlaying,
      "outputVolume": session.outputVolume,
      "inputs": route.inputs.map { "\($0.portType.rawValue):\($0.portName)" },
      "outputs": route.outputs.map { "\($0.portType.rawValue):\($0.portName)" },
    ]
  }

  /// Имена установленных опций категории (сырой OptionSet в логе нечитаем).
  private static let knownOptions: [(option: AVAudioSession.CategoryOptions, name: String)] = [
    (.mixWithOthers, "mixWithOthers"),
    (.duckOthers, "duckOthers"),
    (.interruptSpokenAudioAndMixWithOthers, "interruptSpokenAudio"),
    (.allowBluetoothHFP, "allowBluetoothHFP"),
    (.defaultToSpeaker, "defaultToSpeaker"),
    (.allowBluetoothA2DP, "allowBluetoothA2DP"),
    (.allowAirPlay, "allowAirPlay"),
  ]

  private static func optionNames(_ options: AVAudioSession.CategoryOptions) -> [String] {
    var names = knownOptions.filter { options.contains($0.option) }.map(\.name)
    let known = knownOptions.map(\.option).reduce(AVAudioSession.CategoryOptions()) { $0.union($1) }
    let rest = options.subtracting(known).rawValue
    if rest != 0 { names.append("other:\(rest)") }
    return names
  }
}

/// Проигрыватель сигнала удержания (`assets/audio/hold.wav`): `AVAudioPlayer` в
/// текущей аудиосессии звонка, поэтому категорию, маршрут и активацию не трогает.
/// Плеер держим — локальный остановился бы, едва выйдя из области видимости.
/// audioplayers здесь не годится: применяет свой контекст к общей сессии.
/// См. lib/calls.dart `_playHoldTone` (план 26).
final class HoldTonePlayer {
  static let shared = HoldTonePlayer()
  private var player: AVAudioPlayer?

  /// Проигрывает один сигнал с начала. `false` — ассет не загрузился.
  func play(volume: Float = 0.4) -> Bool {
    if player == nil {
      // Ассеты Flutter лежат не в корне бандла, а внутри App.framework — путь
      // к ним даёт только lookupKey(forAsset:).
      let key = FlutterDartProject.lookupKey(forAsset: "assets/audio/hold.wav")
      guard
        let path = Bundle.main.path(forResource: key, ofType: nil),
        let loaded = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
      else { return false }
      loaded.prepareToPlay()
      player = loaded
    }
    guard let player else { return false }
    player.volume = volume
    player.currentTime = 0
    return player.play()
  }
}

/// Отдаёт Flutter активный аудио-выход звонка (тип) и его смену. На iOS маршрут
/// выбирает системный `AVRoutePickerView`; мы лишь ЧИТАЕМ текущий выход из
/// `AVAudioSession.currentRoute` (метод `current`) и шлём обновления по
/// `routeChangeNotification` (EventChannel), чтобы кнопка «Вывод звука» рисовала
/// нужную иконку/подпись. См. lib/audio_routes.dart (activeRouteTypeIos /
/// activeRouteTypeChangesIos) и route_picker_button.dart.
class AudioRouteMonitor: NSObject, FlutterStreamHandler {
  static let shared = AudioRouteMonitor()
  private var sink: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(routeChanged),
      name: AVAudioSession.routeChangeNotification,
      object: nil
    )
    // Отдаём текущий выход сразу, чтобы кнопка не ждала первого события.
    events(AudioRouteMonitor.currentRouteType())
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    NotificationCenter.default.removeObserver(self, name: AVAudioSession.routeChangeNotification, object: nil)
    sink = nil
    return nil
  }

  @objc private func routeChanged(_ notification: Notification) {
    // Нотификация может прийти на произвольном потоке — FlutterEventSink дёргаем
    // на main.
    DispatchQueue.main.async { [weak self] in
      self?.sink?(AudioRouteMonitor.currentRouteType())
    }
  }

  /// Тип текущего выхода (имена совпадают с Dart-enum AudioRouteType).
  static func currentRouteType() -> String {
    guard let port = AVAudioSession.sharedInstance().currentRoute.outputs.first else { return "unknown" }
    switch port.portType {
    case .builtInReceiver: return "earpiece"
    case .builtInSpeaker: return "speaker"
    case .headphones: return "wiredHeadset"
    case .bluetoothA2DP, .bluetoothLE, .bluetoothHFP: return "bluetooth"
    case .carAudio: return "car"
    default: return "unknown"
    }
  }
}

/// Наблюдатель системных звонков (CallKit `CXCallObserver`) — источник ответа на
/// вопрос «занят ли телефон ДРУГИМ звонком»: сотовым (GSM/VoLTE) или чужим VoIP-
/// приложением, интегрированным с CallKit. Свои in-app-звонки Dart отслеживает
/// сам (Calls._hasActiveCall) и передаёт их CallKit-UUID в `excluding`, чтобы не
/// принять собственный звонок за чужой. Наблюдатель удерживается синглтоном
/// (требование Apple), делегат — no-op: массив `calls` читаем по запросу.
/// Регистрируется каналом `net.iperon.messenger/system_call`, см.
/// [AppDelegate.didInitializeImplicitFlutterEngine] и lib/calls.dart.
class SystemCallMonitor: NSObject, CXCallObserverDelegate {
  static let shared = SystemCallMonitor()
  private let observer = CXCallObserver()

  override init() {
    super.init()
    observer.setDelegate(self, queue: DispatchQueue.main)
  }

  // Делегат обязателен для старта наблюдения, но состояние нам не нужно —
  // актуальный список берём из observer.calls в момент запроса.
  func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {}

  /// Идёт ли на этом телефоне исходящий звонок [callId] (наш, через CallKit).
  func isOutgoingCall(_ callId: String) -> Bool {
    guard let uuid = UUID(uuidString: callId) else { return false }
    return observer.calls.contains { $0.uuid == uuid && $0.isOutgoing && !$0.hasEnded }
  }

  /// Есть ли активный (не завершённый) системный звонок, чей UUID не входит в
  /// [excluding] (наши собственные CallKit-звонки). Ringing-входящий тоже считаем
  /// занятостью — телефон уже обрабатывает звонок.
  func hasActiveExternalCall(excluding: Set<String>) -> Bool {
    for call in observer.calls where !call.hasEnded {
      if excluding.contains(call.uuid.uuidString.lowercased()) { continue }
      return true
    }
    return false
  }

  /// Занят ли пользователь ДРУГИМ системным звонком прямо во время нашего —
  /// для сигнала удержания собеседнику. Звонок на удержании (`isOnHold`) не
  /// считаем: значит, активен какой-то другой. Входящий, ещё не отвеченный
  /// (`!hasConnected && !isOutgoing`), считаем только при [includeRinging]:
  /// звонок мимо CallKit iOS прерывает уже на звонке, CallKit-звонок — нет.
  func isOnOtherCall(excluding: Set<String>, includeRinging: Bool) -> Bool {
    for call in observer.calls where !call.hasEnded && !call.isOnHold {
      if excluding.contains(call.uuid.uuidString.lowercased()) { continue }
      if call.hasConnected || call.isOutgoing || includeRinging { return true }
    }
    return false
  }
}

class RoutePickerViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    return RoutePickerPlatformView(frame: frame, args: args)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    return FlutterStandardMessageCodec.sharedInstance()
  }
}

private class RoutePickerPlatformView: NSObject, FlutterPlatformView {
  private let picker: AVRoutePickerView

  init(frame: CGRect, args: Any?) {
    picker = AVRoutePickerView(frame: frame)
    picker.prioritizesVideoDevices = false
    super.init()

    if let params = args as? [String: Any] {
      if let tint = params["tint"] as? NSNumber {
        picker.tintColor = RoutePickerPlatformView.color(fromARGB: tint.intValue)
      }
      if let activeTint = params["activeTint"] as? NSNumber {
        picker.activeTintColor = RoutePickerPlatformView.color(fromARGB: activeTint.intValue)
      }
    }
    picker.backgroundColor = .clear
  }

  func view() -> UIView {
    return picker
  }

  private static func color(fromARGB argb: Int) -> UIColor {
    let a = CGFloat((argb >> 24) & 0xFF) / 255.0
    let r = CGFloat((argb >> 16) & 0xFF) / 255.0
    let g = CGFloat((argb >> 8) & 0xFF) / 255.0
    let b = CGFloat(argb & 0xFF) / 255.0
    return UIColor(red: r, green: g, blue: b, alpha: a)
  }
}

/// Откуда установлено приложение — для обновления через тот же канал
/// (lib/components/app_update/app_update_common.dart, docs/plans/app-updates.md §3).
/// Канал `net.iperon.messenger/app_update`, протокол как у Android
/// (AppInstallSource.kt): `installSource` → {testFlight (bool)}. Чек TestFlight —
/// `sandboxReceipt` (debug-сборки тоже дают sandbox).
enum AppUpdateBridge {
  static func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "net.iperon.messenger/app_update", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "installSource":
        let receipt = Bundle.main.appStoreReceiptURL?.lastPathComponent
        result(["testFlight": receipt == "sandboxReceipt"])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// Признаки производительности для `DevicePerformance` (lib/device_performance.dart).
/// Канал `net.iperon.messenger/device_performance`, протокол как у Android
/// (DevicePerformance.kt): `info` → {ram (байты), cores, powerSave}; из натива —
/// `powerSave` (bool), когда включили / выключили режим энергосбережения.
final class DevicePerformanceBridge {
  static let shared = DevicePerformanceBridge()

  private var channel: FlutterMethodChannel?
  private var observer: NSObjectProtocol?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "net.iperon.messenger/device_performance", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "info":
        let info = ProcessInfo.processInfo
        result([
          "ram": NSNumber(value: info.physicalMemory),
          "cores": info.activeProcessorCount,
          "powerSave": info.isLowPowerModeEnabled,
        ])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
    if let observer { NotificationCenter.default.removeObserver(observer) }
    observer = NotificationCenter.default.addObserver(
      forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main
    ) { [weak self] _ in
      self?.channel?.invokeMethod("powerSave", arguments: ProcessInfo.processInfo.isLowPowerModeEnabled)
    }
  }
}
