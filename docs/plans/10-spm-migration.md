# 10-spm-migration — Миграция нативных зависимостей с CocoaPods на Swift Package Manager

**Статус:** in progress (с 2026-11-30)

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
  `_deploy_macos.yaml` удаляется.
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
- [ ] 7. Прекоммиты (`dart format lib`, `flutter analyze`, `flutter test`),
  регенерация `INDEX.md` перед docs-коммитами.

## Тестирование

- [🤖] `dart format lib` (без изменений), `flutter analyze` — чисто,
  `flutter test` — зелёные (прогон перед коммитами шагов 1–2).
- [🤖] Юнит-тесты: регрессий в Dart-коде быть не должно (изменения только
  нативной сборки) — полный прогон как страховка: 1551 passed, 5 skipped.
- [ ] Ревью качества кода через Kimi (`task review` — `kimi -p`): найденные
  проблемы исправлены или отклонены с обоснованием.
- [ ] e2e (устройства; TestFlight): release-сборка iOS на реальном устройстве —
  вход, входящие пуши с расшифровкой через NotificationService, запрос и работа
  микрофона/контактов/уведомлений, звонки с CallKit; macOS — нотаризованная
  сборка по `scripts/macos_release.sh`, appcast и автообновление Sparkle.
- [ ] Пользовательская приёмка: TestFlight-билд на своём устройстве — пуши в
  фоне, звонки, разрешения; macOS — установка DMG, автообновление.

## Открытые вопросы

- ~~Охват: только iOS или iOS + macOS?~~ решено: iOS + macOS в одном плане.
- ~~Пин SwiftProtobuf в SPM?~~ решено: upToNextMajor от 1.38.
