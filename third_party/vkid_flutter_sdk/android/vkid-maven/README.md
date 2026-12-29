# vkid-maven — вендоренные артефакты VK ID SDK (Android)

Локальный maven-репозиторий с артефактами `com.vk.id` 2.6.0 и
`com.vk.id.captcha` 0.0.10. Подключается в
`third_party/vkid_flutter_sdk/android/build.gradle` (`allprojects →
repositories`, первый в списке, content-фильтр `com.vk.id` /
`com.vk.id.captcha`); основной nginx-repo (nexus-external.vkteam.ru) в
разрешении этих групп больше не участвует.

## Зачем

2026-12-28 VK вычистил стабильные версии из Nexus: `com.vk.id` 2.6.0
(14 модулей), `com.vk.id.captcha` 0.0.10, `ru.ok.tracer` 1.0.0-beta.1 —
в `maven-metadata.xml` остались только альфы, файлы отдают 404. Холодные
CI-раннеры без Gradle-кэша перестали собираться (v0.0.740–743), пины на
альфы не помогают (альфа-линия тянет captcha 0.0.10 — тоже удалён).
Артефакты сняты с Gradle-кэша машины разработчика и завендорены в git —
включая `ru.ok.tracer` (резолвится из vkid-maven, Nexus не нужен).
Подробности и таймлайн — `docs/plans/37-vk-id-sdk-artifacts.md`.

## Состав

```
com/vk/id/<модуль>/2.6.0/<модуль>-2.6.0.{pom,aar}
  analytics, common, group-subscription-common, group-subscription-compose,
  logger, multibranding-common, multibranding-compose, multibranding-internal,
  network, onetap-common, onetap-compose, tracking-core, tracking-tracer, vkid
com/vk/id/captcha/<модуль>/0.0.10/<модуль>-0.0.10.{pom,aar}
  vkid-captcha, okhttp-interceptors
ru/ok/tracer/<модуль>/1.0.0-beta.1/<модуль>-1.0.0-beta.1.{pom,aar}
  tracer-lite-crash-report, tracer-lite-performance-metrics, tracer-base,
  tracer-lite-commons, tracer-manifest
```

`ru.ok.tracer` — зависимости tracking-tracer (аналитика OK), тоже вычищены
из Nexus 2026-12-28 и завендорены здесь; резолвятся из vkid-maven через
content-фильтр `ru.ok.tracer` в `third_party/vkid_flutter_sdk/android/
build.gradle` (репозиторий vkid-maven подключён с этим фильтром).

Все POM стабильной линии реконструированы из альфа-POM 2.6.0-alpha03 той же
генерации (sed версии; у `logger` метод сверен с уцелевшим оригинальным
`logger-2.6.0.pom` — совпадение зависимостей байт-в-байт). POM captcha —
координаты без зависимостей.

## Как поднять версию SDK

VK может вычистить новую версию из Nexus так же внезапно — **полный граф
артефактов снимай в Gradle-кэш до того, как они исчезнут**, и коммить сюда.

1. Поднять версию в `third_party/vkid_flutter_sdk/android/build.gradle`
   (`com.vk.id:onetap-compose:<версия>`).
2. Прогнать резолв с обновлением кэша (артефакты осядут в
   `~/.gradle/caches/modules-2/files-2.1/com.vk.id[/com.vk.id.captcha]/…`):
   ```sh
   cd android && ./gradlew :app:dependencies --refresh-dependencies
   ```
   Если Nexus уже 404-ит — взять граф из кэша прошлой сборки или с зеркала.
3. Скопировать AAR в `vkid-maven/…/<модуль>/<версия>/`; POM — оригинальный,
   если Nexus отдал, иначе реконструировать из ближайшей живой генерации
   (сверить с оригиналом по уцелевшему модулю, как в п. «Метод» ниже).
4. Обновить все вхождения версии в POM'ах sibling-модулей (граф ссылаются
   друг на друга по версиям — см. `dependencies` в существующих POM).
5. Проверить сборку холодным резолвом:
   ```sh
   cd android && ./gradlew :app:checkReleaseDuplicateClasses --refresh-dependencies
   ```
6. Закоммитить новые артефакты + обновить этот README (состав/версии).

### Проверка целостности POM-реконструкции

Уцелевший оригинальный POM любой версии той же мажорной линии (`logger`
пережил чистку 2026-12-28) — эталон: секция `<dependencies>` реконструкции
должна совпасть с ним по группе/артефакту/версии/scope каждого dep.

## Подводные камни

- **Пин `flutter_webrtc` в pubspec.yaml** — точный (`flutter_webrtc: 1.8.0`
  в паре с livekit_client 2.16.0). Даунгрейд livekit_client на старую
  версию (например 2.14.0 ↔ 1.6.3) требует одновременной правки этого пина:
  ручная правка только pubspec.lock откатывается `pub get` молча обратно
  (конфликт с точным пином — так «откат» v0.0.745 уехал с тем же 2.16.0).
- Nexus отдаёт артефакты нестабильно (TLS до `.36`-гейта может виснуть,
  IPv6-путь к нему сломан) — `curl -4`.
- Мониторинг состояния Nexus и релизов VK ID —
  `.github/workflows/monitor_vk_artifacts.yaml` (ежедневно).
