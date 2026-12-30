# 39-windows-client — Windows-клиент (x64)

**Статус:** in progress (2026-12-30)

## Цель

Пользователь Windows получает нативный клиент Iperon на том же коде, что macOS: QR-вход, сообщения, файлы, фото, видео и голосовые, уведомления и трей, затем звонки с демонстрацией экрана — установщик без прав администратора, автообновление и сборка в CI по тегу `v0.0.N`.

Сегодня таргета `windows/` в репозитории нет, а весь нативный «десктопный» слой (окно, трей, уведомления, доступ к микрофону и камере, обновления, подготовка видео) написан на Swift только для macOS. План добавляет C++-раннер с тем же контрактом канала `net.iperon.messenger/desktop`, закрывает плагины без Windows-реализаций (`video_player`, `flutter_image_compress`) и доводит клиент до установщика, автообновления и релиза в общем GitHub Release. Сервер (`SessionOSWindows`, QR-вход, приём звонков десктопом) и nginx (`download.iperon.net/windows/…`) уже готовы. Основа плана — аудит Codex от 2026-12-30 (пять отчётов: зависимости и нативные ассеты, каналы и гейты, звонки/медиа/криптография, сборка и CI, сервер), сверенный с кодом; он заменяет устаревший §15 архивного плана `desktop-client.md`.

## Принятые решения

- **Тот же репозиторий и приложение, новый таргет `windows/`** (Flutter 3.50, C++-раннер на CMake). Ядро, cubits, репозитории, криптография и стек звонков общие; платформенно-зависимое — только в раннере и гейтах `AppPlatform`. Альтернатива отклонена: отдельное приложение или репозиторий — копия ядра и двойная поддержка.

- **Порядок работ: сначала мессенджер, затем звонки** (ответ пользователя 2026-12-30). Сначала рабочий мессенджер — вход, сообщения, файлы, медиа, уведомления, трей, установщик, обновления; затем отдельными шагами того же плана — звонки 1-на-1 и групповые с E2EE и демонстрация экрана. `AppPlatform.hasCalls` расширяется на Windows только на шаге звонков: до него скрыты действия звонка и настройки звонков (`hasCalls`), capability `calls` не объявляется, сервер не зовёт десктоп без capability (`internal/models/sessions.go:86–130`), звонковые пуши не приходят. `hasScreenShare` перестаёт равняться `hasCalls` — отдельный гейт, включается своим шагом. Альтернатива отклонена: первый публичный выпуск только со звонками — задержка выпуска на недели; звонки отдельным планом — теряются порядок и общая приёмка.

- **Что остаётся мобильным** (как на macOS): секретные чаты, диктовка в голосовых (планы 28–31), запись видео-сообщений (план 32; просмотр остаётся), адресная книга, галерея, QR-сканер, CallKit. Запись голосовых — классическая (`record_windows`, Media Foundation, AAC-LC): тот же жест, что на Android ниже 13, без зоны «Текст». Пакет `camera` на Windows не подключается — камера в звонках и её проверка идут через WebRTC.

- **Платформы: только x64, Windows 10 и новее** (Flutter 3.50 поддерживает Windows 10/11). ARM64 — позже: x64-приложение работает на ARM-устройствах через эмуляцию.

- **Нативный слой — C++ в раннере, контракт канала `net.iperon.messenger/desktop` не меняется**: 25 методов и 3 события реализуются в `windows/runner/` (`desktop_channel.cpp`, `tray_icon.cpp`, `notifications.cpp`, `app_updater.cpp`, `video_channel.cpp`), Dart-сторона `lib/desktop.dart` общая, зеркалом — `macos/Runner/MainFlutterWindow.swift`. Альтернатива отклонена: пакеты `tray_manager`/`local_notifier` — вторая система со своей моделью и платформенными ветками в Dart, а на мобильных `flutter_local_notifications` перехватил бы делегат пушей. Новые методы канала добавляются только вместе с no-op на macOS.

- **Приоритеты канала**: «старт» — `setTrayMenu`, `requestNotifications`, `notificationSettings`, `listWidth`, `idleSeconds` (их ждёт `runApp`, молчащий обработчик повесил бы старт); «паритет с macOS» — `setBadge`, `showNotification`/`removeNotification`, `showWindow`, `requestAttention`/`cancelAttention`, `setListWidth`, `launchAtLogin`/`setLaunchAtLogin`, `mediaAccess`/`requestMediaAccess`, `openPrivacySettings`; «звонки» — `audioOutputs`, `playSound`/`playTestSound`, `stopSound` (список динамиков на десктопе идёт из канала — `lib/media_devices.dart:32`); «позже» — `showTextMenu` (пока Flutter-меню; `revealFile` уже работает из Dart через `explorer /select,`). Каждый нативный обработчик обязан ответить на вызов — даже заглушкой: `Desktop._invoke` молчит при ошибке, и неответ повис бы навсегда.

- **Окно и трей**: крестик скрывает окно в трей (стрим живёт), выход — пункт «Завершить» в меню трея и завершение обновлением. Одна копия приложения (именованный мьютекс, второй запуск поднимает окно). Размер и положение запоминаются, минимум 380×500, DPI и несколько мониторов, значок трея переживает перезапуск Explorer (`TaskbarCreated`). Бейдж на кнопке панели задач — `ITaskbarList3::SetOverlayIcon`, привлечение внимания — `FlashWindowEx`, бездействие — `GetLastInputInfo`, автозапуск — `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`, ширина списка — `HKCU\Software\Iperon`. Тёмная рамка окна следует теме приложения (`DWMWA_USE_IMMERSIVE_DARK_MODE`). Альтернатива отклонена: пакеты `windows_single_instance`/`launch_at_startup` — зависимости ради трёх строк в раннере, где C++ всё равно нужен.

- **Уведомления — toast через WinRT** (`ToastNotificationManager`, AUMID `net.iperon.messenger`): тап → `notificationTap` (окно вперёд + маршрут), «Ответить» → `notificationReply`. Toast требует ярлыка в «Пуске» с AUMID — его ставит установщик; у распакованной сборки из CI и у `flutter run` тостов нет, для проверки сборку ставят установщиком. Статус уведомлений на десктопе везде берётся из `Desktop.notificationAccess()`: `SettingsNotificationsCubit.checkPermission()` (`lib/cubit/settings/settings_notifications_cubit.dart:177–185`) спрашивает `permission_handler`, чей Windows-плагин всегда отвечает «granted».

- **Микрофон и камера**: `mediaAccess`/`requestMediaAccess` через `AppCapability` — реально проверяется только микрофон (`permission_handler_windows` проверяет один микрофон, на остальное отвечает «granted»; `record.hasPermission()` на Windows всегда `true`), `openPrivacySettings` открывает `ms-settings:privacy-microphone` / `privacy-webcam` / `privacy-notifications`.

- **Видео-плеер: Windows-бэкенд `video_player_media_kit`** (+ `media_kit_libs_windows_video`), включается только на Windows (`VideoPlayerMediaKit.ensureInitialized(windows: true)`); экраны с `VideoPlayerController` (`media_viewer`, `video_editor`, `video_message_player`) не меняются — у самого `video_player` Windows-реализации нет (`UnimplementedError`). Лицензия libmpv (LGPL) попадает в список лицензий «О приложении». Альтернатива отклонена: переписать три экрана на `media_kit_video` — дублирование ради одной платформы; архивный `video_player_win` — пакета больше нет.

- **Фото: общий помощник JPEG с Windows-веткой на pure-Dart `image`** (изолят: EXIF-поворот, изменение размера, качество) для четырёх вызовов `FlutterImageCompress` — `lib/chats/media_prepare.dart:74,92`, `lib/chats/video_prepare.dart:262`, `lib/components/desktop_image_crop.dart:33` (смена аватара сегодня упала бы). Альтернатива отклонена: отправлять оригиналы — EXIF не вычищается, файлы в разы больше.

- **Видео-канал `net.iperon.messenger/video` — Media Foundation** (ответ пользователя 2026-12-30). `windows/runner/video_channel.cpp` реализует контракт `VideoCompressor.swift`/`VideoCompressor.kt`: `info` — `IMFSourceReader` (размеры с учётом поворота, длительность, битрейт, превью-кадр в JPEG через WIC), `frames` — кадры для редактора, `compress` — декодирование → `CLSID_VideoProcessorMFT` с `IMFVideoProcessorControl` (кадрирование, масштаб, поворот, зеркало) → `IMFSinkWriter` (H.264 + AAC в MP4; обрезка — позицией чтения, mute — без звуковой дорожки), событие `progress`, `cancel` — кооперативный флаг. Кодирование только H.264 — его принимают все платформы; Dart-контракт `lib/chats/video_prepare.dart` не меняется. Альтернатива отклонена: FFmpeg — готовые сборки (gyan.dev, BtbN) распространяются по GPLv3, а своя LGPL-сборка — отдельный конвейер; «без сжатия» отклонено пользователем как уступка. Ограничение: HEVC (видео с iPhone) декодируется только при системном декодере («Расширения видео HEVC», платное, часто предустановлено производителем ПК); без него `info`/`compress` для HEVC невозможны — такое видео уходит оригиналом, и пользователь об этом узнаёт явно (шаг 15). Воспроизведение HEVC работает всегда: libmpv приносит свои декодеры.

- **Ресурсы PE фиксируются до первого публичного билда**: `CompanyName=net.iperon`, `ProductName=Iperon`, `InternalName=net.iperon.messenger`, `FileDescription=Iperon`, `OriginalFilename=Iperon.exe` — от них `path_provider_windows` строит `%APPDATA%\net.iperon\Iperon` (support: `iperon.db`, аккаунты, аватары) и `%LOCALAPPDATA%\net.iperon\Iperon` (cache: медиа). AUMID — `net.iperon.messenger`.

- **Версия в PE**: числовая `FILEVERSION`/`PRODUCTVERSION` = `major,minor,patch,<попытка>` (каждая часть ≤ 65535, общий номер `N×100+attempt` не влезает уже с v0.0.655), строковая `ProductVersion` = `X.Y.Z+<общий номер>` — её читает `package_info_plus` (делит по `+`). Общий build number из `scripts/build_number.sh` не меняется — TestFlight, Sparkle и Android продолжают его использовать.

- **VC++ runtime app-local**: `msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll` рядом с exe (Flutter их не кладёт) — копируются из Visual Studio на раннере и на ПК в шагах сборки.

- **Подпись кода: первый выпуск без подписи** (ответ пользователя 2026-12-30). Шаг подписи Authenticode в release-скрипте есть и включается секретами — как подпись macOS; без них установщик неподписан, рядом со ссылкой идёт инструкция по SmartScreen («Подробнее → Выполнить в любом случае»). Альтернатива отклонена: покупать сертификат до выпуска — закупка и проверка организации задерживают первый выпуск; на корректность обновлений подпись не влияет — их заверяет отдельный EdDSA-ключ WinSparkle.

- **Установщик — Inno Setup, per-user без UAC** (`PrivilegesRequired=lowest`, `%LOCALAPPDATA%\Programs\Iperon`): ярлык «Пуска» с AUMID (нужен для тостов), запись в «Установка и удаление программ», ярлык на рабочем столе по желанию, VC++ runtime, `AppMutex`, тихий режим `/SILENT /SUPPRESSMSGBOXES /NORESTART` для автообновления. Имена файлов: `Iperon-<версия>.exe` и постоянный `Iperon.exe` — оба уже раздаёт nginx (`docs/nginx/download.iperon.net.conf:77–93,131–138` в репозитории сервера). Альтернатива отклонена: MSIX вне Store — требует доверенной подписи и без неё не ставится, плюс новые location в nginx; MSIX для Microsoft Store подписывает сам Store (сертификат не нужен), но Store не делаем — ответ пользователя 2026-12-30, подробно в конце раздела.

- **Автообновление — WinSparkle** (DLL и lib в раннере, `app_updater.cpp`): фид `https://download.iperon.net/windows/appcast.xml`, отдельная пара EdDSA-ключей (секрет `WINSPARKLE_ED_PRIVATE_KEY`), проверка раз в 4 часа, как на macOS, «Проверить обновления…» в меню трея → `checkForUpdates`. `latestVersion` (тихая проверка для «О приложении») — если у WinSparkle не окажется тихого запроса, возвращается пустая строка и экран показывает версию из `package_info_plus`; `updatesEnabled` — false в debug и без ключа. Альтернатива отклонена: без автообновления пользователи Windows остаются на первой версии навсегда.

- **Сборка и проверка — CI плюс физический ПК** (ответ пользователя 2026-12-30). Ручной workflow `windows.yaml` (`workflow_dispatch`) на `windows-latest` собирает release x64 в ZIP-артефакт со смоук-тестом. Основной цикл разработки — на физическом ПК с Windows в той же локальной сети, что и рабочая станция агента (ответы пользователя 2026-12-30): агент подключается к нему по SSH (встроенный OpenSSH-сервер, оболочка по умолчанию — PowerShell), при этом **разрешение на SSH к этому ПК дано на всё время плана 39** — единственное исключение из правила «спрашивать перед каждой сессией», каждый сеанс связи указывается в отчёте; на ПК стоят Git, Flutter 3.50.0 и Visual Studio 2022 с нагрузкой «Разработка классических приложений на C++». По SSH агент синхронизирует рабочее дерево (`tar` по SSH из `git ls-files -co --exclude-standard`, без push в GitHub; `.env*` и `lib/firebase_options.dart` — один раз отдельно), запускает `flutter analyze`, `flutter test`, `flutter build windows`, ставит сборки установщиком, снимает скриншоты и забирает логи. Интерактив (жесты, звонки, уведомления вживую) — через окно удалённого доступа на станции агента (RustDesk, Windows App) либо руками пользователя, а скриншоты и логи всё равно снимает агент: приложение, запущенное по SSH, рабочего стола не получает. Альтернатива отклонена: только CI — цикл правки 10–20 минут и без экрана; виртуальная машина на станции — процессор ARM, то есть Windows 11 ARM64, а не целевой x64. Сборочные зависимости CI: нагрузка C++ в Visual Studio, CMake ≥ 3.23 (`record_windows`), NuGet (`audioplayers_windows`, `local_auth_windows`, `permission_handler_windows`), «Режим разработчика» (симлинки плагинов), сетевые загрузки при конфигурации — libwebrtc (`flutter_webrtc`), Firebase C++ SDK (`firebase_core`: Windows-плагин собирается, хотя Firebase на Windows не инициализируется), `sqlite3mc.x64.windows.dll` (`sqlite3` с `source: sqlite3mc`) и `livekit_ffi` с GitHub; libsodium — MSBuild из исходников (MSVC, короткие пути из-за лимита `MAX_PATH` у `cl.exe`).

- **Релиз в CI**: reusable `_deploy_windows.yaml` по образцу `_deploy_macos.yaml` (inputs `flutter_version`, `build_name`, `build_number`, `publish`; секреты объявлены явно — `secrets: inherit` нет), `scripts/windows_release.sh` в Git Bash на раннере: сборка → VC++ DLL → проверка PE (версия, x64) → Inno Setup (`iscc`) → подпись Authenticode при наличии секретов → EdDSA-подпись WinSparkle → `appcast-windows.xml`. Вызовы — из `build_and_deploy.yaml` (`needs: [Version, Test]`) и `windows.yaml`, секреты форвардятся из каждого caller, кэши — по образцу `warm_cache.yaml`, `actionlint` на изменённых workflow. До пользовательской приёмки — только артефакт (`publish=false`). Правило выпусков: Windows-файлы публикуются в общий GitHub Release на каждый тег вместе с macOS; версионный установщик неизменяем (nginx кэширует его на 30 дней), исправленный публичный билд — новый тег. Альтернатива отклонена: перезаписывать `Iperon-<версия>.exe` — пользователи получали бы разные файлы под одной версией. Порядок публикации: `latest` по-прежнему ставит macOS-скрипт (`scripts/macos_release.sh:250–254`); Windows-скрипт никогда не создаёт релиз с `--latest` и не переключает `latest` — грузит установщики, а `appcast-windows.xml` последним; перед финальным `--latest` macOS-скрипт ждёт до 20 минут актив `Iperon.exe` в релизе, иначе постоянная ссылка `download.iperon.net/windows/Iperon.exe` (кэш nginx — 5 минут) отдаёт 404, пока более медленная Windows-сборка не догнала; не дождался — переключает и пишет предупреждение в лог. Альтернатива отклонена: последовательные job'ы (`deploy_macos` после `deploy_windows`) — плюс 40–60 минут к каждому выпуску.

- **Раздача — прямой ссылкой `https://download.iperon.net/windows/Iperon.exe`** (README, поддержка, тестеры); сайт не трогаем (ответ пользователя 2026-12-30: на сайте прямых ссылок нет с 2026-12-10). Альтернатива отклонена: раздел загрузок на сайте — отдельное решение по другому репозиторию.

- **Сервер не меняется**: `SessionOSWindows = 4`, `IsDesktop()`, `ReceivesCalls()`, QR-вход, приём crash-репортов и метрики уже знают `os=4`. Мелочи — в репозитории сервера отдельным коммитом, клиента не блокируют: `windows` в фильтр платформ обращений админки и MCP (`internal/admin/views/tickets.templ:12`), название ОС в retention, тесты «Windows + capability `calls`» и «Windows QR» — по желанию.

- **Что в этом плане не делаем**: ARM64, Microsoft Store, глубокие ссылки `iperon://` и MIDI (на macOS не реализованы), диктовка и запись видео-сообщений на Windows, своя сборка FFmpeg, нативное `showTextMenu`. По Store (ответ пользователя 2026-12-30: не нужен): Store подписывает пакет сам и снял бы проблему SmartScreen, но публикация из аккаунта со страной «Россия», по сообщениям разработчиков (Q&A Microsoft, 27.10.2026), блокируется на отправке без официального объяснения, сам Store в РФ доступен пользователям нестабильно, а Store-сборка — отдельная работа (обновления через Store, автозапуск и уведомления через манифест; оценка +5–8 дней). Пересмотр — отдельным планом.

## Шаги

- [x] 1. Дефекты Dart первого запуска (исправляют и macOS): `lib/repositories/device.dart` — создавать каталоги support/cache до открытия БД (debug-подкаталог сегодня создаётся только внутри `_separateDebugData` на миграции, чистый старт падает — `sqlite_async` каталоги не создаёт); `IS_DELETE_DATABASE` в debug не должен удалять ключи `databasePassword*` release из общего secure storage (`flutter_secure_storage_windows` один на debug и release); `lib/chats/media_files.dart:78` — `setKeyboardPaste` только на iOS (нативного обработчика вне iOS нет); `lib/cubit/auth/auth_sdk.dart:74–81` — ловить `MissingPluginException` у VK (комментарий обещает пустую строку для платформ без плагина, но `MissingPluginException` — не `PlatformException`; тогда существующий гейт `vkSignInAvailable` прячет кнопку и на Windows); `lib/cubit/auth/auth_cubit.dart:27–28` — `_reportCrashlyticsError` под `hasFirebase` (на Windows Firebase нет); `lib/cubit/auth/auth_qr_cubit.dart:62–63` и `lib/cubit/auth/auth_login_completer.dart:65–69` — ошибки `package_info_plus`/`device_info_plus` не роняют QR-вход. Юнит-тесты. (commits 3dc90f6, 49fe490, e2576bb)

- [x] 2. Ссылка обновления по платформе: `lib/components/app_update/app_update_common.dart:110–119` — на Windows открывать `/windows/Iperon.exe` (сейчас `/macos/Iperon.dmg`), текст кнопки — по платформе. Юнит-тест. (commit 8de90fb)

- [ ] 3. Таргет `windows/`: `flutter create --platforms=windows --org net.iperon .` (проверить, что изменились только `windows/` и `.metadata`); `BINARY_NAME "Iperon"`, окно 1100×760, минимум 380×500, иконка (многоразмерный `.ico` из `app_icon_1024.png`); `Runner.rc` — `CompanyName`, `ProductName`, `InternalName`, `FileDescription`, `OriginalFilename`, версия `major,minor,patch,<попытка>` и строка `X.Y.Z+<общий номер>`; AUMID в `main.cpp` (`SetCurrentProcessExplicitAppUserModelID`).

- [ ] 4. Ручной workflow `windows.yaml` (`workflow_dispatch`, входы `build_name` и `publish=false`): checkout, Flutter 3.50.0, восстановление `lib/firebase_options.dart` (+ `dart format`), `.env`/`.env.development`, `flutter pub get`, `flutter build windows --release --build-name --build-number`, смоук-тест на PowerShell (комплектность DLL, запуск, процесс жив 20 с, завершение; логи — артефакт), ZIP-артефакт `Iperon-windows-x64`. Смоук-запуск release-сборки ходит на прод как неавторизованный клиент (экран QR просит токен) — допустимо. Замерить холодную сборку и объём загрузок (libwebrtc, Firebase C++ SDK, sqlite3mc, livekit_ffi, libsodium). Итоги спайка — в этот план.

- [ ] 5. Подключение к ПК и первая сборка на нём: на ПК — OpenSSH-сервер (`Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0`, автозапуск `sshd`, оболочка по умолчанию — PowerShell), Git, Flutter 3.50.0, Visual Studio 2022 (нагрузка C++), «Режим разработчика»; на станции — адрес ПК в `~/.ssh/config` (в репозиторий не попадает); синхронизация дерева по SSH, `flutter doctor`, debug- и release-сборки на реальной машине (DPAPI + `sqlite3mc` в release, QR-вход, сообщения), скриншот и логи по SSH; проверка управления через окно удалённого доступа; раздел README «Подготовка Windows-ПК»; найденное — исправлениями в этом шаге.

- [ ] 6. Установщик Inno Setup (`windows/installer/Iperon.iss`): per-user без UAC, VC++ runtime, ярлык «Пуска» с AUMID (`AppUserModelID` в `[Icons]` либо `PKEY_AppUserModel_ID` при первом запуске), `AppMutex`, тихий режим; в CI — тихая установка и запуск установленной копии (второй смоук). До автообновления ставится руками.

- [ ] 7. Гейты и статус уведомлений: `SettingsNotificationsCubit.checkPermission()` — на десктопе `Desktop.notificationAccess()`; в настройках «Общие» (`lib/screens/settings/settings_general_material.dart:49–57`, маршрут `lib/routers.dart:2273–2278`) пункт «Звонки» — только при `hasCalls`; вкладка «Звонки» остаётся (индексы веток фиксированы), но при `!hasCalls` показывает заглушку «Звонки появятся в следующем обновлении» вместо пустой истории (`lib/screens/home/home_material.dart`, `lib/screens/home/calls_material.dart:82,236`; i18n `ru`/`en`); `lib/screens/chats/compose_desktop_keys.dart:60–61` — Meta+V только на macOS, Ctrl+V — везде. Юнит-тесты гейтов.

- [ ] 8. Файлы, буфер, пути: папка загрузок на Windows (`lib/screens/settings/settings_data_material.dart:93`, `lib/chats/media_files.dart:218` — сейчас только macOS) и отображение путей; `p.join` вместо `/` в `lib/logger_file.dart:52–57`, `lib/screens/settings/developer_export_logs.dart:23`, `lib/calls.dart:5008,5018`; `_safeName` (`lib/chats/media_files.dart:383`) — зарезервированные имена Windows (`CON`, `NUL`, `LPT1`…), точки и пробелы в конце; BMP из буфера обмена → PNG через `image` (`pasteboard` на Windows отдаёт BMP, сегодня сохраняется как `.png`); подписи `passcodeAndBiometric`/`biometricUnlock` («биометрия») — на Windows «Windows Hello» (`local_auth_windows` спрашивает PIN или Hello, отпечаток — не единственный путь); эмодзи-флаги (в Segoe UI Emoji их нет) — проверить, при необходимости fallback-шрифт. Юнит-тесты `_safeName`.

- [ ] 9. `video_player` на Windows: зависимости `video_player_media_kit` и `media_kit_libs_windows_video`, регистрация `VideoPlayerMediaKit.ensureInitialized(windows: true)` только на Windows, проверка `media_viewer`/`video_editor`/`video_message_player` (звук, `mixWithOthers`, скорость, размер дистрибутива), лицензия libmpv в списке лицензий.

- [ ] 10. Фото: общий помощник JPEG (EXIF-поворот, размер, качество) с Windows-веткой на `image` в изоляте — для четырёх вызовов `FlutterImageCompress`; юнит-тесты Windows-ветки (pure Dart, на любой ОС): ориентация, размеры, качество.

- [ ] 11. Канал `desktop`, каркас и окно: новые `.cpp` вносятся в список источников `windows/runner/CMakeLists.txt`; шаблонный CMake собирает с `/W4 /WX`, поэтому сторонние заголовки (C++/WinRT, WinSparkle) подключаются как `SYSTEM`; `windows/runner/desktop_channel.cpp` — обработчик каждого метода (неработающие — честные заглушки, не молчание), `listWidth`/`setListWidth`, `idleSeconds`; окно: крестик — в трей, одна копия (мьютекс, второй запуск поднимает окно), размер/положение, минимум, DPI, `TaskbarCreated`; тёмная рамка по теме приложения (`setWindowTheme`, на macOS no-op).

- [ ] 12. Трей, бейдж, автозапуск: `Shell_NotifyIconW`, меню из `setTrayMenu` («Открыть», «Проверить обновления…», «Завершить»; событие `menuCommand`), счётчик непрочитанных в подсказке, `setBadge` — `ITaskbarList3::SetOverlayIcon`, `requestAttention`/`cancelAttention` — `FlashWindowEx`, `showWindow`, `launchAtLogin`/`setLaunchAtLogin` — ключ `Run`.

- [ ] 13. Уведомления: WinRT toast с AUMID, `showNotification`/`removeNotification`, события `notificationTap` (окно вперёд + маршрут) и `notificationReply`, `notificationSettings`, `requestNotifications`. Проверяются на установленной сборке (шаг 6).

- [ ] 14. Микрофон и камера: `mediaAccess`/`requestMediaAccess` через `AppCapability`, `openPrivacySettings`; голосовые — классическая запись `record_windows`, отказ в микрофоне — явная ошибка, а не «не записалось» без причины.

- [ ] 15. Видео-канал, часть 1: `windows/runner/video_channel.cpp` — `info` (`IMFSourceReader`, размеры с поворотом, длительность, битрейт, превью JPEG через WIC) и `frames`; отсутствующий HEVC-декодер и ошибки подготовки — не молчать: в `chat_common.dart:1105–1115` при правках пользователя возвращать ошибку с повтором, а не отправлять оригинал.

- [ ] 16. Видео-канал, часть 2: `compress` (Video Processor MFT → `IMFSinkWriter`, H.264 + AAC), событие `progress`, `cancel`; редактор видео на Windows включён.

- [ ] 17. WinSparkle: DLL и lib в раннере, `app_updater.cpp`, ключи EdDSA (публичный — в рантайм, приватный — секрет CI), `checkForUpdates`, `latestVersion`, `updatesEnabled`, пункт «Проверить обновления…» в трее.

- [ ] 18. Релиз в CI: `.github/workflows/_deploy_windows.yaml` (reusable, по образцу `_deploy_macos.yaml`), `scripts/windows_release.sh`, `appcast-windows.xml`, вызовы из `build_and_deploy.yaml` и `windows.yaml`, секреты объявлены и форвардятся из каждого caller, кэши в `warm_cache.yaml`, `actionlint`; установщик перед загрузкой кладётся под именем, не совпадающим с exe приложения (в релизе `Iperon.exe` — это установщик). `publish=false` до приёмки. Windows-скрипт не ставит `latest`; в `scripts/macos_release.sh` — ожидание актива `Iperon.exe` перед финальным `--latest` (до 20 минут, затем — с предупреждением в лог).

- [ ] 19. Звонки: `lib/platform.dart` — `hasCalls` включает Windows, `hasScreenShare` — отдельный гейт; динамики — как на macOS: `MediaDevices.speakers()` (`lib/media_devices.dart:32`) через `Desktop.audioOutputs()`, выбор — `Room.setAudioOutputDevice` (`lib/calls.dart:2101`); в раннере — `audioOutputs` (WASAPI, `IMMDeviceEnumerator`; id конечной точки — тот же, что ждёт WebRTC), `playSound`/`playTestSound`/`stopSound` (рингтон — `lib/components/calls/call_view.dart:513–535`, проверка звука — `lib/screens/settings/settings_calls_material.dart:353`); входящий звонок — `showWindow` и уведомление `call:<id>`; `call_audio` на Windows — `sessionState` с текущим устройством вывода (для `CALLAUDIO session`); групповой E2EE — сверка SAS с мобильным.

- [ ] 20. Демонстрация экрана: `lib/calls.dart:1799–1914` — на Windows не вызывать `Helper.requestCapturePermission()` (бросает вне Android/macOS, `helper.dart:274–284`), пустой список источников — своя ошибка; тексты `lib/components/calls/screen_share_notices.dart` для Windows (сейчас — «предоставьте доступ» как для macOS) + i18n (`ru`, `en`, `dart run slang`); захват по `sourceId` (пикер `screen_source_picker.dart` уже передаёт); включить `hasScreenShare`.

- [ ] 21. Документация: `AGENTS.md` — раздел «Windows» (таргет, раннер и канал `desktop`, подготовка ПК и удалённая сборка по SSH, сборка в CI, установщик, обновления); README — подготовка ПК и сборка под Windows; итоги этапов в этом плане.

- [ ] 22. Сервер (другой репозиторий, отдельный коммит): `windows` в `TicketPlatforms` (`internal/admin/views/tickets.templ:12`), локали админки (`internal/admin/web/locales/{ru,en}.yaml`, ключ `platforms`), описание jsonschema у `tickets_list.platform` MCP (`internal/admin/mcp_tickets.go:75`), тест `internal/admin/tickets_test.go:343–352` (фильтр `windows` перестаёт быть невалидным), название ОС в retention.

- [ ] 23. Прекоммиты (`dart format lib`, `flutter analyze`, `flutter test`), регенерация `INDEX.md` перед docs-коммитами.

## Тестирование

- [ ] `dart format lib` (без изменений), `flutter analyze` — чисто,
  `flutter test` — зелёные.
- [ ] Юнит-тесты: дефекты первого запуска (каталоги данных, `IS_DELETE_DATABASE`,
  гейт `setKeyboardPaste`, `MissingPluginException` у VK), ссылка обновления по
  платформе, `_safeName` (зарезервированные имена Windows, точки и пробелы в
  конце), Windows-ветка помощника JPEG (pure Dart — на любой ОС), разбор
  ответов `video`-канала в Dart; тесты с переводами — `await AppLocale.ru.build()`
  в setUpAll.
- [ ] Ревью качества кода через Codex (`task review` — `codex exec`): найденные
  проблемы исправлены или отклонены с обоснованием.
- [ ] e2e (ПК с Windows в локальной сети ↔ iPhone и Android; `cmd/testpeer`
  сервера как «второй телефон»; сборки, установка, скриншоты и логи — по SSH,
  интерактив — через удалённый доступ или руки пользователя): чистая Windows 11 x64 → установка без UAC → QR-вход → сообщения и
  файлы (выбор, перетаскивание, вставка из буфера) → фото с EXIF-поворотом →
  видео: отправка, просмотр, редактор → голосовые → уведомления (тап,
  «Ответить», отключённые в системе) → трей, бейдж, закрытие в трей, вторая
  копия, автозапуск → локальная блокировка с Windows Hello → звонок 1-на-1 и
  групповой с E2EE (сверка SAS), выбор динамика, демонстрация экрана →
  обновление N→N+1 (WinSparkle) → debug- и release-данные не пересекаются.
- [ ] Пользовательская приёмка: на физическом ПК — UX Material в окне 1100×760
  и при масштабах 100–200%, тёмная и светлая тема (включая рамку окна),
  плотность текста как на macOS, установка и первый запуск по инструкции со
  SmartScreen.

## Открытые вопросы

- ~~Звонки и демонстрация экрана в первом выпуске?~~ решено: в плане, после
  сообщений — отдельными шагами (19–20).
- ~~Видео-канал: FFmpeg или Media Foundation?~~ решено: Media Foundation,
  полный контракт (`info`/`frames`/`compress`); FFmpeg отклонён — готовые
  сборки под GPLv3.
- ~~Подпись кода?~~ решено: первый выпуск без подписи; шаг Authenticode
  остаётся в скрипте и включается секретами.
- ~~Где собирать и тестировать?~~ решено: физический ПК с Windows плюс CI
  `windows-latest`.
- ~~Как агент добирается до Windows-ПК?~~ решено: ПК в той же локальной сети;
  SSH с рабочей станции разрешён на время плана 39 (исключение из правила для
  одного хоста), интерактив — через окно удалённого доступа или руки
  пользователя.
- ~~Раздача?~~ решено: прямая ссылка `download.iperon.net/windows/Iperon.exe`,
  сайт не трогаем.
- ~~Microsoft Store?~~ решено: не делаем. Store подписывает пакеты сам
  (сертификат не нужен), но публикация из аккаунта с РФ, по сообщениям,
  заблокирована на отправке, а Store в РФ доступен пользователям нестабильно;
  пересмотр — отдельным планом.
- Сертификат Authenticode — когда и у какого центра. Не блокирует: первый
  выпуск без подписи, шаг включается секретами после решения владельца.
- HEVC на Windows — подсказывать ли установку «Расширений видео HEVC» устройствам
  без системного декодера. Не блокирует: без декодера видео уходит оригиналом с
  явным сообщением; выясняется на шаге 15.
- Тихая проверка версии в WinSparkle для `latestVersion`. Не блокирует: без неё
  «О приложении» показывает версию из PE через `package_info_plus`; выясняется
  на шаге 17.
- ARM64. Не блокирует: x64 идёт на ARM через эмуляцию; отдельный план.
- Эмодзи-флаги и плотность текста на реальном ПК. Не блокирует: проверяются на
  шаге 8 и приёмке, правки — в тех же шагах.
- Рефакторинг «Finalize Release» (общий latest сегодня ставит macOS-скрипт).
  Не блокирует: текущая схема работает, отдельный план.
- Глубокие ссылки `iperon://` и MIDI на Windows. Не блокирует: на macOS не
  реализованы; отдельный план по желанию.
