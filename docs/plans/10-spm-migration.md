# 10-spm-migration — Миграция нативных зависимостей с CocoaPods на Swift Package Manager

**Статус:** done (2026-12-01; в работе с 2026-11-30, выпущено в v0.0.677; e2e на устройствах и живой цикл Sparkle пользователем не подтверждены, шаг 8 не закоммичен)

## Цель

Нативные iOS- и macOS-сборки больше не зависят от CocoaPods: все зависимости
приходят через Swift Package Manager, Podfile/Pods-инфраструктура удалена.
Flutter перестаёт предупреждать о необходимости ручной миграции, CI теряет
лишний pod install и пин версии CocoaPods, нативная сборка становится проще и
быстрее. На поведение приложения миграция не влияет — это инфраструктурное
изменение с полным прогоном сборок и пушей как страховкой.

## Принятые решения

- **Охват: iOS + macOS в одном плане** (по решению пользователя). Причина одна
  на обе платформы — переход Flutter на SPM; на macOS остаётся один pod Sparkle,
  миграция маленькая, но завершает уход от CocoaPods в проекте полностью.
- **SPM уже включён и работает** — в Flutter 3.50 включён по умолчанию; все
  37 iOS-плагинов и macOS-плагины резолвятся через SPM (в Podfile.lock осталось:
  iOS — Flutter-заглушка + SwiftProtobuf; macOS — FlutterMacOS-заглушка +
  Sparkle). Мигрируем только остатки, плагины не трогаем. `warm_cache.yaml`
  (resolvePackageDependencies) не меняется — уже SPM-based.
- **SwiftProtobuf → SPM** (`github.com/apple/swift-protobuf`, upToNextMajor от
  1.38 — по решению пользователя) в target NotificationService. Нижняя граница
  сохраняет требование из комментария в Podfile: рантайм не ниже
  protoc-gen-swift, которым сгенерирован `push_payload_v1.pb.swift`; комментарий
  переносится рядом с package-зависимостью. Альтернатива (точная версия 1.38.1)
  отклонена: Package.resolved всё равно фиксирует версию, а upToNextMajor
  подхватывает патчи 1.x автоматически.
- **post_install-хук с PERMISSION_* удаляется как мёртвый код**:
  permission_handler_apple 9.6.5 резолвится через SPM, его Package.swift
  включает разрешения по ключам Info.plist
  (NSMicrophoneUsageDescription и NSContactsUsageDescription есть в
  Runner/Info.plist, уведомления включены по умолчанию). Переносить макросы в
  build settings не нужно — SPM-целям они не применяются, механизм полностью
  заменён пакетом.
- **Уточнение при закрытии (ревью Kimi): сборка из Xcode.app — исключение.**
  Пакет ищет Info.plist приложения через рабочую директорию: `flutter run`,
  `flutter build` и CI (xcodebuild из папки приложения) находят корень, а
  сборка, запущенная из Xcode.app (рабочая директория `/`), — нет, и все
  разрешения компилируются выключенными (`denied`), пока не задан
  `launchctl setenv PERMISSION_HANDLER_INFO_PLIST …`. На релизы не влияет: в
  объекте плагина от сборки после удаления Podfile подтверждены
  `PERMISSION_MICROPHONE=1`, `PERMISSION_CONTACTS=1`, `PERMISSION_CAMERA=1`,
  `PERMISSION_PHOTOS=1`, `PERMISSION_NOTIFICATIONS=1`, остальные 0. При
  закрытии код не менялся, оговорка описана в AGENTS.md (локальный файл): для
  нативной отладки из Xcode она обходится переменной окружения
  (`launchctl setenv PERMISSION_HANDLER_INFO_PLIST <репо>/ios/Runner/Info.plist`,
  перезапуск Xcode, очистка DerivedData). Альтернативы на будущее: задача
  `task xcode` с тем же `launchctl setenv`; path-зависимость плагина внутри
  репозитория — тогда пакет находит приложение без переменной окружения.
- **RunnerTests** — заглушка без импортов плагинов: после миграции ничего не
  требует, удаляются только Pods-ссылки из проекта.
- **iOS-остатки удаляются целиком**: Podfile, Podfile.lock, Pods/, фазы
  `[CP] Check Pods Manifest.lock` и `[CP] Copy Pods Resources`, ссылки
  Pods_Runner / Pods_NotificationService / Pods_RunnerTests, Runner.xcworkspace.
  fastlane и Gemfile не трогаем (заливают готовый IPA, в Gemfile только
  fastlane).
- **Sparkle → SPM** (`github.com/sparkle-project/Sparkle`, upToNextMajor от
  2.9) в macOS Runner. `scripts/macos_release.sh` переключается на sign_update
  из релизного архива Sparkle с GitHub с пином той же версии — в SPM-пакете
  CLI-утилиты нет.
- **CI**: из `_deploy_testflight.yaml` поиск upload-symbols чистится от
  ios/Pods (fallback на build/DerivedData остаётся); шаг «Pin CocoaPods» в
  `_deploy_macos.yaml` удаляется. Триггер и ключ SPM-кэша (`warm_cache.yaml`,
  `_deploy_testflight.yaml`) завязаны на `pubspec.lock` и `Package.resolved`
  iOS-проекта — вместо удалённого `ios/Podfile`.
- **НЕ делаем в этом плане**: предупреждение Apple ITMS-90725 (iOS 26.5 SDK →
  27) — отдельная тема с дедлайном апрель 2027, решается обновлением образа
  раннера CI без правок репозитория.

## Шаги

- [x] 1. iOS: подключить swift-protobuf через SPM в target NotificationService
  (upToNextMajor от 1.38) с комментарием о совместимости с protoc-gen-swift;
  проверить сборку расширения. (commit 9bb55bd)
- [x] 2. iOS: удалить остатки CocoaPods — Podfile, Podfile.lock, Pods/,[CP]-фазы
  и Pods_* ссылки из Runner.xcodeproj, Runner.xcworkspace; чистка поиска
  upload-symbols в `_deploy_testflight.yaml`. (commit 013c217; `warm_cache.yaml`
  переключён на `-project ios/Runner.xcodeproj` — workspace был и там)
- [x] 3. iOS: локальная проверка — полный запуск на симуляторе (native-плагины
  требуют полного прогона, не hot restart), сборка NotificationService без
  Pods-линковки. Проверено: `flutter build ios --debug --simulator` без
  pod install (141 с против 216 с), запуск на iPhone 17e (iOS 26.5) — экран
  логина отрисовался, логи без критичных ошибок, SwiftProtobuf вшит в appex
  (6562 символа).
- [x] 4. macOS: подключить Sparkle через SPM в Runner (upToNextMajor от 2.9),
  удалить macOS Podfile, Podfile.lock, Pods/ и [CP]-фазы/ссылки.
  (commit e24cb8d; разрешился Sparkle 2.10.1)
- [x] 5. macOS: правка `scripts/macos_release.sh` — sign_update из релизного
  архива Sparkle (пин версии, локальный кэш); удаление шага «Pin CocoaPods» из
  `_deploy_macos.yaml`. (commit f538cc5)
- [x] 6. macOS: локальная release-сборка (`flutter build macos --release`),
  запуск, проверка автообновления в собранном приложении. Проверено: сборка
  прошла (Sparkle.framework в Contents/Frameworks), приложение запустилось,
  Sparkle загружен в процесс (lsof), механика скачивания/распаковки
  sign_update из релизного архива 2.10.1 отработала по-настоящему. Полный цикл
  автообновления (appcast → DMG → апдейт) — в e2e/приёмке.
- [x] 7. Прекоммиты (`dart format lib`, `flutter analyze`, `flutter test`),
  регенерация `INDEX.md` перед docs-коммитами. Сделано 01.12: `dart format lib` —
  690 файлов, без изменений; `flutter analyze` — чисто; `flutter test` — 1566
  пройдено, 5 skipped.
- [x] 8. Остатки, найденные при закрытии (ревью Kimi): триггер `paths` и ключ
  SPM-кэша в `warm_cache.yaml` и `_deploy_testflight.yaml` — `Package.resolved`
  iOS-проекта вместо удалённого `ios/Podfile`; комментарий про утилиты Sparkle в
  `AppInfo.xcconfig` (в SPM-пакете их нет — релизный архив); build-фаза FlutterFire
  без мёртвой Pods-ветки. Внесено 01.12; не закоммичено — ждёт согласования.

## Тестирование

- [🤖] `dart format lib` (без изменений, 690 файлов), `flutter analyze` — чисто,
  `flutter test` — зелёные (1566 пройдено, 5 skipped, 2026-12-01; прогоны перед
  коммитами шагов 1–2 и перед закрытием).
- [🤖] Юнит-тесты: регрессий в Dart-коде быть не должно (изменения только
  нативной сборки) — полный прогон как страховка: 1551 passed, 5 skipped
  (2026-11-30), 1566 passed, 5 skipped (2026-12-01).
- [🤖] Релизы v0.0.677–v0.0.681 (миграция целиком — с v0.0.677): «Build and
  Publish» зелёный во всех пяти — TestFlight (`upload-symbols` найден в
  `build/ios/SourcePackages`, dSYM загружены), Android, macOS
  (`scripts/macos_release.sh` на CI: universal, Developer ID, нотаризация app и
  DMG Accepted, подпись Sparkle, appcast опубликован).
- [🤖] iOS, сборка после удаления Podfile (2026-12-01): флаги компиляции объекта
  `permission_handler_apple` — `PERMISSION_MICROPHONE=1`,
  `PERMISSION_CONTACTS=1`, `PERMISSION_CAMERA=1`, `PERMISSION_PHOTOS=1`,
  `PERMISSION_NOTIFICATIONS=1`, остальные 0 — набор по ключам `Info.plist`;
  `flutter build ios --debug --simulator` собран и после правки build-фазы
  FlutterFire.
- [🤖] macOS, опубликованный артефакт 0.0.681 (2026-12-01): DMG подписан
  Developer ID, нотаризован и stapled, Gatekeeper принимает
  (`source=Notarized Developer ID`); внутри Sparkle 2.10.1 целиком (Autoupdate,
  Updater.app, XPC-сервисы) с hardened runtime; EdDSA-подпись DMG из appcast
  сходится с `SUPublicEDKey` приложения.
- [🤖] Ревью качества кода через Kimi (`task review -- 51ae90d..f538cc5`,
  2026-12-01): три замечания — (1) сборка из Xcode.app без
  `PERMISSION_HANDLER_INFO_PLIST` компилирует разрешения выключенными:
  подтверждено по исходникам пакета, на `flutter build`/CI не влияет (см.
  «Принятые решения»), задокументировано в AGENTS.md; (2) мёртвый триггер
  `ios/Podfile` и ключ SPM-кэша без `Package.resolved` — исправлено (шаг 8);
  (3) устаревший комментарий про `macos/Pods/Sparkle/bin/generate_keys` —
  исправлено (шаг 8).
- [ ] e2e (устройства; TestFlight): release-сборка iOS на реальном устройстве —
  вход, входящие пуши с расшифровкой через NotificationService, запрос и работа
  микрофона/контактов/уведомлений, звонки с CallKit; macOS — нотаризованная
  сборка по `scripts/macos_release.sh`, appcast и автообновление Sparkle.
  Пользователем не подтверждено на 2026-12-01. Проверено агентом: нотаризованная
  сборка и appcast — пять релизов v0.0.677–v0.0.681 и артефакт 0.0.681 (см.
  выше); расширение NotificationService собрано и загружено в TestFlight вместе
  с приложением; на Mac пользователя стоит SPM-сборка 0.0.677 из CI-DMG
  (установлена вручную 30.11). Не проверено: расшифровка пушей, запрос
  разрешений и CallKit на устройстве; живой цикл автообновления Sparkle
  (appcast → DMG → апдейт).
- [ ] Пользовательская приёмка: TestFlight-билд на своём устройстве — пуши в
  фоне, звонки, разрешения; macOS — установка DMG, автообновление. Не
  подтверждено пользователем на 2026-12-01 — план закрыт по команде
  «закрой план 10» с этой оговоркой.

## Открытые вопросы

- ~~Охват: только iOS или iOS + macOS?~~ решено: iOS + macOS в одном плане.
- ~~Пин SwiftProtobuf в SPM?~~ решено: upToNextMajor от 1.38.
