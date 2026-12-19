# 27-screen-share — демонстрация экрана в звонке

**Статус:** in progress (с 2026-12-19)

## Цель

В звонке Iperon можно показать собеседникам свой экран: весь экран устройства на телефоне, экран или окно на Mac.
Кнопка на экране звонка запускает демонстрацию — у собеседника она занимает главный экран, а камеры уходят в
маленькие плитки; в групповом звонке её видят все. Демонстрация шифруется тем же ключом, что и остальное медиа
звонка. Сегодня шаринга нет нигде — ни в клиенте, ни в настройках сервера.

## Принятые решения

- **Ответы пользователя (AskUserQuestion, 2026-12-19).** Платформы — все три, шагами macOS → Android → iOS. На
  iPhone передаём весь экран устройства через Broadcast Upload Extension. Кнопка на телефоне — меню «Ещё»
  (…). Выключатель в админке — `calls.screenShareEnabled`, по умолчанию выключен: включается, когда нагрузка
  на SFU проверена; сервер выкладывается тегом раньше версии клиента.

- **Остановка трансляции на iOS** (уточнение по ходу, 2026-12-19; заголовок ReplayKit из SDK iOS 27.3, доки
  Apple). Снятие публикации (`setScreenShareEnabled(false)`) трансляцию расширения не останавливает — его
  просят отдельно (`BroadcastManager().requestStop()`, Darwin-уведомление `iOS_BroadcastRequestStop`;
  `BroadcastManager` не вынесен в публичный API `livekit_client` 2.14.0 — импортируется из `src/`). У
  `RPBroadcastSampleHandler` единственный способ закончить трансляцию самому — `finishBroadcastWithError:`,
  и он показывает пользователю ошибку; метода `finishBroadcastNoError` не существует (описка в шаге 10).
  Тихо заканчивает `finishBroadcastWithError:nil` из ObjC — так делают `client-sdk-swift`
  (`LKObjCHelpers.finishBroadcastWithoutError`) и Telegram. Поэтому на iOS просьба расширению уходит **до**
  снятия публикации, с ожиданием окончания не дольше 0,5 с: сокет, закрытый приложением первым, расширение
  считает сбоем и показывает ошибку. В SDK iOS 27 расширения трансляции объявлены устаревшими («No longer
  supported», замена — ScreenCaptureKit; во `flutter_webrtc` 1.6.3 для iOS её нет) — расширение продолжает
  работать. *Альтернатива отклонена:* собственный нативный канал вместо `BroadcastManager` — дублировал бы
  механизм SDK и его состояние трансляции.

- **Ревью Codex (2026-12-19, по незакоммиченным шагам 4–12).** Исправлено:
  - флаг выключили во время показа или ожидания — «Прекратить» / «Отменить» остаются: флаг держит только
    запуск;
  - кнопки зовут явные `startScreenShare` / `stopScreenShare`, а не переключатель (`toggleScreenShare`
    убран): пока меню открыто, показ мог закончиться системным интерфейсом, и «Прекратить» по переключателю
    запускал бы новый;
  - трансляция расширения, начатая вне запуска из звонка (пикер пережил таймаут, конец звонка или
    выключение флага), гасится сразу — иначе индикатор записи висел бы до ручной остановки;
    `BroadcastManager.shouldPublishTrack` не трогаем: подтверждение в системном пикере после отмены или
    таймаута — осознанный запуск, экран показывает его с «Прекратить»;
  - сбой натива (плагин недоступен) не маскируется пустым списком источников или отказом в разрешении —
    бросает дальше, и запуск отвечает `failed` вместо совета перезапустить приложение;
  - сервис Android не останавливается, пока запускается новый показ или уже идёт (снятие публикации могло
    ждать сигналинга дольше);
  - в расширении: кадр, который не удалось подготовить, не оставляет отправку висеть до конца трансляции;
    таймер подключения к сокету гаснет с концом трансляции.
  Отклонено:
  - прерывать асинхронный запуск по отмене и таймауту — системные диалоги модальны, «Отменить» под ними не
    нажать, а подтверждение после таймаута — выбор пользователя; смену звонка ловит `_isOurRoom`;
  - возвращать `failed`, если публикация осталась после снятия, — SDK убирает публикацию из локального
    состояния первым действием, состояние выводится из публикаций, захват к этому моменту остановлен (или
    гасится вместе с сервисом на Android);
  - гонка `dataToSend` / `byteIndex` в `SampleUploader` — новый кадр принимается только после отправки
    предыдущего (атомарный `isReady`), так что одновременного доступа нет;
  - обработка `.endEncountered` в `SocketConnection` — EOF уже обрабатывается чтением нулевой длины в
    `.hasBytesAvailable`.

- **Исходные факты** (код клиента, исходники `livekit_client 2.14.0` и `flutter_webrtc 1.6.3` из pub-cache,
  сервер `d9b94d5`; 2026-12-19):
  - Шаринга нет нигде: ни в клиенте (`lib`, `ios`, `android`, `macos`, `protos`), ни на сервере.
  - Сервер менять нужно только ради флага: `callToken` (`internal/api/v1.go`) чеканит JWT с грантами join /
    canPublish / canSubscribe без ограничения источников — публикация дорожки `SCREEN_SHARE` разрешена уже
    сейчас. Протокол звонка и конфиг SFU не трогаем.
  - iOS. `LocalParticipant.setScreenShareEnabled(true)` без идущей трансляции лишь показывает системный пикер
    ReplayKit и возвращает `null`. Дорожку публикует сам SDK по событию расширения `iOS_BroadcastStarted` и
    снимает по `iOS_BroadcastStopped` — в том числе когда пользователь прекратил трансляцию системным
    интерфейсом. Кадры идут из Broadcast Upload Extension приложения через unix-сокет `rtc_SSFD` в контейнере
    App Group (JPEG). Нужны target расширения и ключи Info.plist приложения `RTCAppGroupIdentifier` и
    `RTCScreenSharingExtension`. App Group `group.net.iperon.messenger` уже есть в entitlements Runner и
    NotificationService.
  - Android. `getDisplayMedia` плагина — `MediaProjection`. `createVirtualDisplay` на Android 10+ требует
    запущенный foreground-сервис типа `mediaProjection`; на Android 14+ (targetSdk приложения ≥ 34) — ещё
    разрешение `FOREGROUND_SERVICE_MEDIA_PROJECTION` и согласие пользователя ДО старта сервиса. Своих
    сервисов у плагинов нет, в манифесте приложения foreground-сервисов нет вовсе. Согласие одноразовое.
    Остановку системной плашкой плагин наружу не отдаёт (`MediaProjection.Callback.onStop` — no-op).
  - macOS. `flutter_webrtc` захватывает через ScreenCaptureKit (macOS 13+; на 12 — `RTCDesktopCapturer`).
    Источники — `rtc.desktopCapturer.getSources` (экраны и окна), разрешение «Запись экрана» —
    `Helper.requestCapturePermission()` (`CGPreflightScreenCaptureAccess` / `CGRequestScreenCaptureAccess`).
    Runner без App Sandbox. Выданное в Системных настройках разрешение macOS применяет после перезапуска
    приложения.
  - E2EE. `E2EEManager` SDK ставит frame cryptor на каждую опубликованную и подписанную дорожку с
    шифрованием (кроме AV1; звонок идёт на VP8 по умолчанию). Перевод нового шифратора на текущий индекс
    ключа уже делает обработчик `LocalTrackPublishedEvent` в `Calls`.
  - Клиент. `TrackSubscribedEvent` и `_adoptRemoteTracks` берут любую видео-дорожку без проверки источника —
    дорожка демонстрации собеседника перебила бы камеру. `_syncRemoteVideo`, `_syncFocus`,
    `remoteVideoTrackOf` смотрят только `source == camera`.
  - UI. Экран звонка один на все платформы (`lib/components/calls/call_view.dart`), Cupertino/Material-дублей
    нет. Ряд кнопок на телефоне: до 5 кнопок по 58 pt при боковых отступах 24. На 375 pt доступно 327 pt —
    шестая кнопка (348 pt) не помещается даже на 390 pt.
  - CI. TestFlight подписывает Runner и Notification Service Extension вручную профилями из секретов
    (`_deploy_testflight.yaml`: профили прописываются в xcconfig целей и в ExportOptions; вызывает его только
    `build_and_deploy.yaml`).

- **Слои.** `Calls` (`lib/calls.dart`) → `CallSnapshot` / `CallState` (+ `dart run build_runner build
  --delete-conflicting-outputs`) → `call_view.dart` (+ новые `lib/components/calls/call_more_menu.dart` и
  `screen_source_picker.dart`); i18n (+ `dart run slang`). Натив: Android — `ScreenShareService.kt` и канал
  `net.iperon.messenger/screen_share`; iOS — target `BroadcastUpload` в `ios/Runner.xcodeproj`. SQLite и
  протокол звонка не трогаем. Новых Dart-зависимостей нет: захват уже в прямых зависимостях (`livekit_client`,
  `flutter_webrtc`). Gem `xcodeproj` установлен — target в проект добавляем разовым скриптом.

- **Выключатель.** Как у групповых звонков (`calls.groupEnabled`): runtime-ключ админки с признаком `Client`
  уходит в `ClientConfig`, клиент читает его через `Settings` (`.env` в debug → сервер). Пока флаг выключен,
  пункта «Поделиться экраном» в интерфейсе нет. *Альтернатива отклонена пользователем:* без флага — SFU стоит
  на одной VDS, а отключить демонстрацию без релиза было бы нельзя.

- **Камера и демонстрация — разные дорожки.** `Calls.remoteVideoTrack` остаётся камерой собеседника (в группе
  — фокусом); добавляются `Calls.localScreenTrack` и `Calls.remoteScreenTrack` (дорожка на сцене).
  `TrackSubscribedEvent` и `_adoptRemoteTracks` берут камеру только по `source == camera`. Демонстрацию
  пересчитывает один `_syncScreenShare()` по публикациям комнаты с `source == screenShareVideo` и не muted —
  из событий `TrackPublished` / `TrackUnpublished` / `TrackMuted` / `TrackUnmuted` / `TrackUnsubscribed`, при
  позднем входе и после `RoomReconnected`. Свою — `_syncLocalScreenShare()` по публикации локального
  участника. Состояние выводится из публикаций комнаты, а не ставится вручную: на iOS дорожку публикует и
  снимает SDK. *Альтернатива отклонена:* брать первую видео-дорожку, как сейчас, — демонстрация перебивала бы
  камеру, а после остановки `_remoteVideoTrack` указывал бы на снятую дорожку.

- **Меню «Ещё» на телефоне** (ответ пользователя). В ряду управления появляется кнопка «…»
  (`HugeIcons.strokeRoundedMoreHorizontal`); в меню уходят «Поделиться экраном» и «Позвать ещё» (прямая кнопка
  приглашения на мобильных исчезает). Ряд остаётся максимум из пяти кнопок — микрофон, аудио-выход, камера,
  смена камеры, «…» — и помещается, как сейчас. Кнопка «…» показывается в активном звонке, когда есть хоть один
  пункт: флаг демонстрации включён или включены групповые звонки. iOS — `CupertinoMenuAnchor`
  (`consumeOutsideTaps: true`, `useRootOverlay: true`), Android — `showActionsMaterial`. На десктопе меню нет:
  в ряду прямые кнопки — «Поделиться экраном» (переключатель) и «Позвать ещё» как сейчас. Пункт меняется по
  состоянию: «Поделиться экраном» → в ожидании «Отменить» → во время демонстрации «Прекратить демонстрацию»;
  пока демонстрация идёт, кнопка «…» подсвечена. *Альтернативы отклонены пользователем:* иконка в левом верхнем
  углу; шестая кнопка в ряду (кнопки ряда пришлось бы уменьшить с 58 до 50 pt).

- **Раскладка «сцена»** (решение агента; так в Zoom, Meet и WhatsApp). Пока кто-то показывает экран,
  демонстрация занимает главный экран целиком с `VideoViewFit.contain` на тёмном фоне (при `cover` текст по
  краям обрезается). Камера собеседника — маленькая плитка у левого края, своя камера — прежнее
  перетаскиваемое мини-окно; тап по мини-окну камеры не меняет их местами. Своя демонстрация не рендерится: на
  iOS трансляция захватывает и само приложение («зеркальный коридор»). Вместо неё пояснение «Вы
  демонстрируете экран». Мини-окно iOS (PiP) показывает демонстрацию, пока она идёт. *Альтернатива
  отклонена:* демонстрация плиткой того же размера, что камера, — экран нечитаем.

- **Перекрытие сцены** (ответ пользователя, AskUserQuestion 2026-12-19; после e2e-прогонов v0.0.710).
  Плитка собеседника, своё мини-окно и плашка состояния («Вы демонстрируете экран» и т.п.) закрывают
  демонстрацию постоянно. Панель управления автоскрытие уже умеет (4 с бездействия, тап возвращает) —
  во время демонстрации гаснут вместе с ней и все три плавающих элемента, в том числе на десктопе
  (вне сцены десктопная панель остаётся постоянной, как было). Показывающему с телефона это чистит и
  саму трансляцию: она захватывает весь экран устройства, так что панель и плитки видны собеседнику.
  Останов доступен и при скрытой панели: тап → «Прекратить», на Android — «Прекратить» в уведомлении.
  *Альтернативы отклонены пользователем:* убрать плитку собеседника при демонстрации вовсе; уменьшить
  плитки (88×128); оставить как есть.

- **Сцена в групповом звонке.** Демонстрация — над лентой плиток участников. Последняя начатая демонстрация
  держит сцену, пока не прекратится; остальные показывающие получают метку на плитке. Их дорожки всё равно
  подписываются: `adaptiveStream` в звонке выключен, как и у всего видео. Несколько демонстраций на сцене
  одновременно не делаем.

- **Параметры захвата.** Мобильные — 720p / 15 кадров в секунду, десктоп — 1080p / 15. Без системного звука:
  звук остаётся у микрофона звонка (на iOS расширение из примера SDK передаёт только видео, на Android звук
  устройства доступен не для каждого приложения). На Android согласие запрашиваем перед каждым запуском: оно
  одноразовое, а плагин повторно использует сохранённый Intent. На iOS в `RoomOptions.defaultScreenShareCaptureOptions`
  ставим `ScreenShareCaptureOptions(useiOSBroadcastExtension: true)`: SDK публикует дорожку с опциями
  комнаты, а без этого флага плагин захватывает экран самого приложения (`RPScreenRecorder`), а не расширение.
  *Альтернатива отклонена:* 1080p на телефоне — вместе с камерой перегружает кодировщик и канал.

- **Доступна в любом активном звонке, в том числе начатом как аудио.** Появление демонстрации — своей или
  собеседника — переводит звонок в видео (`video: true`), как включение камеры собеседником. Нужны
  подключённая комната и отсутствие переподключения.

- **Ошибки — явно, состояние не «залипает».** Отказ в разрешении, отмена системного пикера и сбой публикации
  возвращают `CallScreenShareResult` (`pending`, `permissionDenied`, `cancelled`, `failed`, `unavailable`);
  экран звонка показывает сообщение (iOS — `showCupertinoDialog`, Android и macOS — `SnackBar`). Ожидание
  согласия держится не дольше 90 секунд: событие «пользователь закрыл пикер» не приходит (iOS — пикер
  расширения, Android — системный диалог), без таймаута кнопка осталась бы в ожидании. Пока идёт ожидание,
  кнопка предлагает «Отменить».

- **Что НЕ делаем в этом плане:**
  - системный звук демонстрации;
  - остановку демонстрации на Android системной плашкой — плагин не сообщает о ней, кадр у собеседника
    застывает, пока показывающий не прекратит из приложения или уведомления (см. «Открытые вопросы»);
  - Windows и Linux — звонков там нет (`AppPlatform.hasCalls`);
  - старый клиент рядом с новым: клиент без этого плана покажет демонстрацию как обычное видео, а если у
    показывающего выключена камера — не покажет вовсе.

## Шаги

- [x] 1. Сервер: флаг `calls.screenShareEnabled`. `protos/client_config_v1.proto` —
  `bool screenShareEnabled = 12`; `task gen` → `internal/api/v1`. `internal/settings/runtime.go` — ключ
  `RuntimeCallsScreenShareEnabled` (`RuntimeBool`, `Default: false`, `Client: true`), `Config.ScreenShareEnabled()`;
  `internal/api/client_config.go` — поле в `clientConfig()`. Таблица runtime-настроек админки строится по
  `settings.RuntimeKeys` — ключ появится сам. Тесты `client_config_test.go`, `runtime_config_test.go`.
  Прекоммиты сервера: `go build ./...`, `go vet ./...`, `go test ./...`, `golangci-lint run ./...`.
  *Сделано:* как описано. (commit e53e246)
- [x] 2. Клиент: флаг. Копия прото в `protos/`, регенерация `lib/protobuf/protos/client_config_v1.pb*.dart`
  (`git diff --stat lib/protobuf` пропорционален); `Settings.screenShareEnabled` = `_flag('SCREEN_SHARE_ENABLED', …)`
  (для отладки — в `.env.development`); `Calls.screenShareEnabled`; `AppPlatform.hasScreenShare`
  (`isMobile || isMacOS`). Тесты. *Сделано:* как описано. (commit 3ced671)
- [x] 3. Сервис: состояние демонстрации, без захвата. `CallSnapshot` / `CallState` (+ `build_runner`):
  `localScreenShare`, `screenSharePending`, `screenShareUserID` (кто на сцене), `screenSharing` у
  `CallParticipantView`. `Calls`: геттеры `localScreenTrack`, `remoteScreenTrack`; `TrackSubscribedEvent` и
  `_adoptRemoteTracks` — только камера; `_syncScreenShare()` и `_syncLocalScreenShare()` (см. «Камера и
  демонстрация»); звонок промоутится в видео при появлении демонстрации; `_syncIosPip` отдаёт демонстрацию,
  пока она идёт; `RoomOptions.defaultScreenShareCaptureOptions` (параметры по платформе, на iOS —
  `useiOSBroadcastExtension: true`); сброс полей в `_teardown`. Тесты: маппинг кубита, выбор сцены (чистая
  функция), камера не подменяется дорожкой демонстрации. *Сделано:* как описано. (commit c5c3588)
- [x] 4. macOS: запуск и остановка. `Calls.startScreenShare({String? sourceId})`, `stopScreenShare()`,
  `toggleScreenShare()` → `CallScreenShareResult`. Гард: комната подключена, звонок не в переподключении,
  флаг включён, `AppPlatform.hasScreenShare`. `screenSharePending` на время согласия и пикера (не дольше 90 с);
  `localScreenShare` ставится только публикацией (шаг 3). Остановка и `_teardown` — `setScreenShareEnabled(false)`.
  Тесты: без комнаты и в переподключении — `unavailable`, снимок не меняется; `_teardown` сбрасывает поля;
  таймаут ожидания на фейковом времени.
  *Сделано:* как описано; при снятии флаг `_screenShareStopping` не даёт событиям комнаты вернуть
  «показываем» из ещё не убранной публикации. (commit 4cc7770)
- [x] 5. macOS: разрешение и выбор источника. `Helper.requestCapturePermission()`; отказ — `permissionDenied`
  и подсказка (Material-десктоп — `SnackBar`): «Разрешите запись экрана в Системных настройках →
  Конфиденциальность и защита → Запись экрана; после разрешения macOS попросит перезапустить Iperon», кнопка
  «Открыть настройки» (`url_launcher`,
  `x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture`).
  `screen_source_picker.dart`: разделы «Экраны» и «Окна» из `rtc.desktopCapturer.getSources`, превью из
  `thumbnail`, Material-стиль проекта (`material_ui`, тема `settingsDevice`); отмена — `cancelled`.
  *Альтернатива отклонена:* `ScreenSelectDialog` из SDK — жёстко светлый built-in Material, в тёмной теме
  чужой. i18n (+ `dart run slang`).
  *Сделано:* как описано; пикер получает список источников колбэком из `Calls`; добавлен итог
  `restartRequired` — разрешение выдано, но macOS применит его после перезапуска приложения; сбой натива не
  маскируется под отказ в разрешении — запуск отвечает `failed`. (commit e4224ba)
- [x] 6. Меню «Ещё» и пояснения. Мобильные: `call_more_menu.dart` — кнопка «…» в ряду управления (и в ряду
  группового звонка), меню по составу из «Меню "Ещё" на телефоне» (см. «Принятые решения»): iOS —
  `CupertinoMenuAnchor`, Android — `showActionsMaterial`; прямая кнопка «Позвать ещё» на мобильных уходит.
  Десктоп: в ряду 1:1 и группового звонка — прямая кнопка «Поделиться экраном», «Позвать ещё» как сейчас.
  Пункт: «Поделиться экраном» (`HugeIcons.strokeRoundedScreenShare`) → «Отменить» (`strokeRoundedCancel01`) →
  «Прекратить демонстрацию» (`strokeRoundedScreenShareOff`); подсветка кнопки «…», пока демонстрация идёт.
  `CallNotice.localScreenShare` — «Вы демонстрируете экран» под таймером, в приоритете после удержаний.
  i18n: `more`, `shareScreen`, `sharingCancel`, `stopSharing`, `sharingScreen`, `sharingScreenTitle`,
  `peerSharingScreen` («{name} демонстрирует экран»), `sharingPermissionTitle`, `sharingPermissionHint`,
  `sharingFailed`, `sharingPickTitle`, `sharingPickScreens`, `sharingPickWindows`, `sharingPickShare`
  (+ `dart run slang`). Тесты: widget-тесты состава меню по платформе и флагам, трёх состояний пункта,
  подсветки «…», пояснения. *Сделано:* как описано. (commit 70a61e4)
- [x] 7. Сцена. 1:1: пока `screenShareUserID` не пуст, главный экран занимает `remoteScreenTrack`
  (`VideoViewFit.contain`, тёмный фон; на десктопе — `_stage`), камера собеседника — плитка у левого края,
  подпись «{name} демонстрирует экран». Групповой звонок: сцена над лентой плиток (высота 112) с той же
  подписью, метка демонстрации на плитке. Остановка возвращает прежнюю раскладку. Тесты: widget-тесты
  раскладок и подписей. *Сделано:* как описано; раскладка и отступы с учётом строки-пояснения в шапке —
  чистые функции в `call_stage.dart` (плитка на десктопе — по верху сцены, на телефоне — как мини-окно
  своей камеры). (commit d52f920)
- [x] 8. Android: сервис. `AndroidManifest.xml`: `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PROJECTION`,
  `<service android:name=".ScreenShareService" android:exported="false"
  android:foregroundServiceType="mediaProjection"/>`. `ScreenShareService.kt`:
  `ServiceCompat.startForeground(…, FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)`, канал уведомлений `screen_share`
  («Демонстрация экрана», «Iperon передаёт экран в звонке»), действие уведомления «Прекратить». Канал
  `net.iperon.messenger/screen_share` (`start`, `stop`, событие `stopped`) в `MainActivity.kt` по образцу
  `HoldTonePlayer`. Строки `res/values{,-ru}/strings.xml`. Нативные правки требуют полного перезапуска.
  *Сделано:* как описано; `start` отвечает, вышел ли сервис на передний план (иначе Dart не начал бы
  захват), «Прекратить» в уведомлении шлёт событие `stopped`. (commit 2e2377f)
- [x] 9. Android: логика. Порядок: согласие (`Helper.requestCapturePermission()`) → старт сервиса →
  `setScreenShareEnabled(true)`. Отказ или сбой — сервис остановлен, `permissionDenied` / `failed`.
  Остановка: снятие публикации → стоп сервиса. Событие `stopped` (кнопка уведомления) → `stopScreenShare()`.
  `_teardown` останавливает сервис. Проверка на устройстве: Android 14+ (согласие до старта сервиса) и 10–13.
  *Сделано:* как описано; сервис гаснет только после снятия публикации, а пока начинается новый показ —
  не трогается; сбой натива — `failed`. Проверка на устройствах — в e2e. (commit 86926dc)
- [x] 10. iOS: расширение. (а) Пользователь, Apple Developer: App ID `net.iperon.messenger.BroadcastUpload` с
  App Group `group.net.iperon.messenger` и профиль App Store Distribution для него; для локальной отладки
  App ID заведёт автоподпись Xcode. (б) Клиент: target `BroadcastUpload` (app-extension, iOS 15.0) в
  `ios/Runner.xcodeproj` — разовым скриптом с gem `xcodeproj`, в репозиторий идёт только результат. Файлы
  `ios/BroadcastUpload/` — по образцу расширения из примера `livekit_client` (Apache-2.0: `SampleHandler.swift`,
  `SampleUploader.swift`, `SocketConnection.swift`, `Atomic.swift`, `DarwinNotificationCenter.swift`): App
  Group `group.net.iperon.messenger`; подписка на `iOS_BroadcastRequestStop` → `finishBroadcastNoError()`
  (в образце её нет — без неё расширение заканчивает трансляцию ошибкой). Entitlements с App Group, Info.plist
  (`com.apple.broadcast-services-upload`, `RPBroadcastProcessModeSampleBuffer`), xcconfig по образцу
  `NotificationService`; target — в «Embed Foundation Extensions» Runner. Info.plist Runner:
  `RTCAppGroupIdentifier`, `RTCScreenSharingExtension`. Проверка сборки: `flutter build ios --debug --no-codesign`.
  *Сделано:* как описано, но: (а) часть «(а) Пользователь» выполнена через App Store Connect API — см. шаг 11;
  (б) в шаге описка — метода `finishBroadcastNoError` не существует, тихо заканчивает
  `finishBroadcastWithError:nil` из ObjC (`BroadcastFinish.m`, так делают client-sdk-swift и Telegram);
  SDK iOS 27 депрекирует расширение — предупреждение снято прагмой (подробнее — «Остановка трансляции
  на iOS» и «Ревью Codex»). В расширение также добавлены Bridging Header и BroadcastFinish.{h,m}.
  (commit 140de68)
- [x] 11. iOS: подпись в CI. `_deploy_testflight.yaml`: секрет `ios_broadcast_provisioning_profile_base64` в
  `workflow_call.secrets`, установка профиля, ручная подпись в `ios/BroadcastUpload/Release.xcconfig`, запись в
  ExportOptions; `build_and_deploy.yaml` передаёт секрет; `actionlint` на изменённых workflow. Проверка
  артефакта в существующем шаге с PlistBuddy: в IPA есть `Payload/Iperon.app/PlugIns/BroadcastUpload.appex`,
  в Info.plist приложения — `RTCScreenSharingExtension`. Секрет в GitHub добавляет пользователь.
  *Сделано:* workflow правлены, `actionlint` без новых замечаний. Apple Developer — через App Store Connect
  API (ключ команды пользователя): App ID `net.iperon.messenger.BroadcastUpload` (UNIVERSAL) с capability
  App Groups; группу `group.net.iperon.messenger` привязал пользователь в портале (через API эндпоинта
  appGroups нет); профиль App Store `Iperon BroadcastUpload App Store` выпущен API на дистрибутивный
  сертификат `WD8A73S4A8` (serial совпадает с сертификатом CI), App Group в entitlements проверена;
  base64 — в секрет `IOS_BROADCAST_PROVISIONING_PROFILE_BASE64` (2026-12-19). До тега нужно закоммитить
  workflow — старый `build_and_deploy.yaml` секрет не передаёт, сборка упадёт на «Install provisioning
  profiles». (commit cabeb1a)
- [x] 12. iOS: логика. Тап → `setScreenShareEnabled(true)`: показывает системный пикер и вернёт `null`, дальше
  — `screenSharePending` до публикации (шаг 3), не дольше 90 с. «Отменить» в ожидании —
  `BroadcastManager().requestStop()` и сброс. Остановка и `_teardown`: `setScreenShareEnabled(false)` и
  `requestStop()`. Прекращение трансляции системным интерфейсом — `iOS_BroadcastStopped` → SDK снимает
  публикацию → `_syncLocalScreenShare()`.
  *Сделано:* как описано, но просьба расширению уходит **до** снятия публикации (в `stopScreenShare`
  и `_teardown`) с ожиданием конца не дольше 0,5 с — иначе сокет, закрытый приложением первым,
  расширение считает сбоем; трансляция, начатая вне запуска из звонка, гасится сразу
  (`_onIosBroadcastChanged`). (commit 6fdef9c)
- [x] 13. Документация и прекоммиты. AGENTS.md: абзац о демонстрации экрана (iOS-расширение и его секрет
  CI, порядок на Android «согласие → сервис → публикация», ограничение системной плашки). `dart format lib`,
  `flutter analyze`, `flutter test`; регенерация `INDEX.md` (`scripts/gen-plan-index.sh`) перед
  docs-коммитами, `scripts/check-plans.sh`.
  *Сделано:* см. «Тестирование»; правки по ревью Codex — см. соответствующий раздел; абзац в AGENTS.md —
  файл gitignored, остаётся локальным. (этот docs-коммит)
- [x] 14. Перекрытие сцены (решение пользователя — «Перекрытие сцены» в «Принятых решениях»). Пока главный
  экран занимает демонстрация, плитка собеседника (`_PeerTile`), своё мини-окно (`_SelfView`) и плашка
  состояния (`RemoteMicPill`) гаснут вместе с панелью управления: те же 4 с бездействия, тап по экрану
  возвращает на 4 с. На десктопе во время демонстрации включается тот же режим автоскрытия (вне сцены
  панель постоянна, как было); в групповом звонке раскладка в потоке — не меняется. В системном мини-окне
  iOS (PiP) плавающих элементов нет. Тесты: widget — во время демонстрации плитки/плашка исчезают по
  таймеру и возвращаются по тапу, вне демонстрации ведут себя как раньше.
  *Сделано:* как описано; условие автоскрытия вынесено в чистую функцию `overlayAutoHides`
  (`call_stage.dart`), плавающие элементы обёрнуты в `StageFloat` (гаснет и перестаёт ловить жесты,
  рендереры не пересоздаются). По ревью Codex: с панелью гаснет только статус демонстрации —
  переподключение и удержание остаются видимыми всегда (`stagePillFades`), автоскрытие замирает на
  время перетаскивания мини-окна. (commit 319410f, ревью — commit cbf4a76)

## Тестирование

- [🤖] `dart format lib` (без изменений), `flutter analyze` — чисто, `flutter test` — зелёные (1811 тестов,
  5 skipped; 2026-12-19).
- [🤖] Юнит-тесты: выбор сцены и «камера не подменяется дорожкой демонстрации» на фейковых публикациях;
  маппинг `CallCubit._fromSnapshot` → новые поля; запуск без комнаты, в переподключении и с выключенным
  флагом возвращает `unavailable` и не меняет снимок; `_teardown` сбрасывает `localScreenShare`,
  `screenSharePending`, `screenShareUserID`; таймаут ожидания на фейковом времени; widget-тесты состава меню
  «Ещё» по платформе и флагам (без пунктов кнопки «…» нет), трёх состояний пункта, подсветки «…», пояснения
  «Вы демонстрируете экран», сцены 1:1 и в группе, подписи «{name} демонстрирует экран», пикера источников.
  Переводы — `await AppLocale.ru.build()` в setUpAll.
- [🤖] Ревью качества кода через Codex (`task review` — `codex exec`): найденные проблемы исправлены или
  отклонены с обоснованием (см. «Ревью Codex» в «Принятых решениях»; 2026-12-19).
- [🤖] Сервер, прекоммиты: `go build ./...`, `go vet ./...`, `go test ./...`, `golangci-lint run ./...`
  (`e53e246`, 2026-12-19).
- [ ] Сервер, стенд: в админке ключ появился и переключается; `CLIENT_CONFIG` отдаёт флаг (после выкладки
  `e53e246`).
- [🤖] Сборки: `flutter build ios --debug --no-codesign` (в `Runner.app/PlugIns/BroadcastUpload.appex`),
  `flutter build macos --debug`, `flutter build apk --debug` — зелёные; `actionlint` по изменённым
  workflow — без новых замечаний (2026-12-19).
- [ ] macOS, агент (`flutter run -d macos`): запрос разрешения и отказ с подсказкой, выбор экрана и окна,
  публикация, остановка кнопкой, отбой во время демонстрации; в собранном бинарнике слинкован ScreenCaptureKit
  (`otool -L`).
- [ ] e2e на устройствах (пользователь: iPhone и Android; второй участник — macOS-клиент отладочной сборки,
  тестовый аккаунт staging; флаг включён в админке стенда, для TestFlight — в админке прода): iPhone показывает
  экран → на Mac сцена; уход из Iperon в другое приложение — демонстрация продолжается; прекращение из Iperon
  и системным интерфейсом; Mac показывает → на iPhone сцена и мини-окно камеры; Android: согласие,
  уведомление foreground-сервиса, демонстрация из другого приложения, «Прекратить» в уведомлении, Android 14+
  и 10–13; групповой звонок; демонстрация в аудиозвонке; E2EE — `call: e2ee tx:<sid> encrypted` для дорожки
  демонстрации, у собеседника есть картинка и звук; отбой во время демонстрации снимает трансляцию и сервис.
- [ ] Сборка TestFlight (тег — по команде пользователя): в IPA есть `BroadcastUpload.appex`, Info.plist
  приложения содержит `RTCScreenSharingExtension`.
- [ ] Пользовательская приёмка: понятность текстов (RU / EN), меню «Ещё» на iPhone и Android, читаемость
  демонстрации на телефоне и на Mac, поведение при отказе в разрешении.

## Открытые вопросы

- ~~Платформы этого плана~~ — решено: все три, шагами macOS → Android → iOS (ответ пользователя 2026-12-19).
- ~~Что передаём с iPhone~~ — решено: весь экран устройства через Broadcast Upload Extension (ответ
  пользователя 2026-12-19).
- ~~Место кнопки на телефоне~~ — решено: меню «Ещё» (…), в него уходят «Поделиться экраном» и «Позвать ещё»
  (ответ пользователя 2026-12-19).
- ~~Выключатель в админке~~ — решено: `calls.screenShareEnabled`, по умолчанию выключен (ответ пользователя
  2026-12-19).
- Остановку демонстрации на Android системной плашкой плагин не отдаёт — нужен патч `flutter_webrtc` (правка
  вверх по течению или форк в `third_party/`; версия пакета пинится `livekit_client`, см. `pubspec.yaml`).
  Отложено, **не блокирует**: остановка из приложения и уведомления работают, после проверки на устройстве —
  отдельным планом.
- Системный звук демонстрации (Android 10+, iOS) — отложен, **не блокирует**: в этом плане звук остаётся у
  микрофона звонка.
- iOS 27 объявляет Broadcast Upload Extension устаревшим (замена — ScreenCaptureKit на iPhone/iPad). Когда
  `livekit_client` / `flutter_webrtc` дадут для iOS путь через ScreenCaptureKit — перейти на него и убрать
  расширение. Отложено, **не блокирует**: расширение продолжает работать на iOS 27, а закреплённые в
  `pubspec.yaml` версии SDK другого пути не дают.
- Имена Darwin-уведомлений SDK (`iOS_BroadcastStarted` / `iOS_BroadcastStopped` / `iOS_BroadcastRequestStop`)
  общесистемные: другое приложение с расширением из примера LiveKit на том же устройстве может прислать их
  нашему (и наоборот). Отложено, **не блокирует**: нужен патч SDK, а для конфликта на устройстве должна идти
  чужая трансляция LiveKit-приложения во время нашего звонка.
