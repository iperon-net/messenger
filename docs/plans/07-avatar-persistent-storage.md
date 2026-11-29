# 07-avatar-persistent-storage — Аватары переживают чистку кэша системой

**Статус:** in progress (2026-11-29; код и тесты закоммичены, приёмка на устройстве впереди)

## Цель

Когда приложение долго не открывали, iOS чистит purgeable-кэш (`NSCachesDirectory`), и аватары
(собеседников, групп/каналов и свой) пропадают: в списке чатов и в навбаре чата вместо фото —
ThumbHash-блюр или генеративная заглушка, пока профильные ответы не докачают файлы заново
(замечено на видео у чата с «Яриком»; сам файл видео к сессии не приложился — воспроизведение
подтверждено описанием и разбором кода). Аватары переезжают в non-purgeable каталог данных
аккаунта и переживают системную чистку; скачивание аватаров больше не задерживает пайплайн
входящих сообщений.

## Принятые решения

- **Аватары хранятся вне purgeable-кэша** — в `<support>/accounts/<accountID>/avatars/`
  (`AccountFiles.avatarsDirName = 'avatars'`). Система чистит только `<cache>`
  (`getApplicationCacheDirectory`); файлы в support-каталоге не трогает. Прецедент —
  `_keepAvatar` в `AccountProfileSync` (копия моего аватара для списка аккаунтов) с комментарием
  «файл кэша система может удалить». Альтернатива отклонена: копия аватара в data-каталоге
  рядом с кэш-оригиналом (без миграции) — двойное хранение, а кэш-копию нельзя удалить
  (FK-каскад стёр бы профиль).
- **Механика — колонка `downloads.persistent` (миграция 55).** `CDNManager.download` получает
  флаг `persistent: true` для аватаров: `targetPath` — в `avatars/`, а не в media-кэш;
  `_downloadState` ребейзит абсолютные пути по флагу строки (смена контейнера iOS после
  обновления). Cache-hit по готовой non-persistent строке при persistent-скачивании мигрирует
  файл (move media → avatars, `setPersistent`) — старые установки самозалечиваются при первом
  профильном обновлении, отдельный стартовый скан не нужен. Альтернатива отклонена: стартовый
  скан-миграция всех аватаров при запуске — лишний проход по БД при каждом старте, тогда как
  профили перечитываются при старте и так.
- **Охват — все аватары**: собеседников (`API.cacheProfile`, `UserAvatar`, `ProfileCubit`,
  `CallCubit`, поиск), групповые (`ChatsRemoteDataSource._groupAvatar`, поиск каналов), свой
  (`MY_PROFILE` в `api.dart`, `SettingsMyProfileCubit`). Все аватарные вызовы `cdn.download`
  получают `persistent: true`; скачивание медиа сообщений (`_download` очереди вложений)
  остаётся в purgeable-кэше. Альтернатива отклонена: только аватары собеседников — проблема
  осталась бы для групп и своего профиля, механика та же.
- **PROFILE-обработчик не ждёт скачивание аватара** (`cacheProfile(payload, waitAvatar: false)`
  в `API._handleMessage`): скачивания идут в фоне, список перечитывается на
  `updateAvatarByCdnID` (таблица `profiles` уже в `_chatTables`), входящие сообщения не
  простаивают в `_dispatch` за докачкой. Гонка двух PROFILE одного пользователя (аватар сняли и
  поставили) возможна и сегодня в поиске (`waitAvatar: false` уже используется) — приемлемо.
- **Учёт места и очистка не меняются по смыслу**: `StorageUsage` и так исключает защищённые
  аватары из `clear()`/`autoClean`; строки persistent-файлов выпадают из скана media-кэша
  естественно (файла в media больше нет). `CDNManager.evict` для persistent-строк удаляет файл
  из `avatars/` тоже (защита от будущих вызовов evict).
- **Что НЕ делаем**: медиа сообщений в non-purgeable хранилище не переносим (объём; докачка
  при открытии чата — штатное поведение); ThumbHash-блюр как offline-плейсхолдер остаётся
  (нужен, пока файл качается); пересмотр `_profileRefreshInterval` не делаем.

## Шаги

- [x] 1. Модель и миграция 55: поле `persistent` в `models.DownloadState` (не
  dart_mappable — build_runner не нужен) и `StoredDownload`
  (`lib/models/download_state.dart`, `lib/repositories/downloads.dart`: `_columns`, `_fromRow`,
  `create`, `setPersistent`), `ALTER TABLE downloads ADD COLUMN persistent INTEGER NOT NULL
  DEFAULT 0;` в `Repositories._initialization()` (следующая после 54). (commit 754ca40)
- [x] 2. `CDNManager`: `download(persistent: true)` — `targetPath` в
  `AccountScope.current.dataSubdir('avatars')` (`_targetPath`), `_downloadState` ребейзит пути
  persistent-строк в `avatars/` вместо media, cache-hit non-persistent + persistent-запрос —
  миграция файла (move, `setPersistent`, обновление путей), `cachedFile` отдаёт по флагу
  строки, `evict` удаляет файл и из `avatars/`. (commit 754ca40)
- [x] 3. Все аватарные скачивания — `persistent: true`: `api.dart` (cacheProfile, MY_PROFILE),
  `user_avatar.dart`, `profile_cubit.dart`, `call_cubit.dart`, `settings_my_profile_cubit.dart`,
  `chats_remote_data_source.dart` (`_groupAvatar`, поиск). Очередь вложений не трогаем.
  (commit 754ca40)
- [x] 4. `API._handleMessage` PROFILE: `cacheProfile(payload, waitAvatar: false)`.
  (commit 754ca40)
- [x] 5. Юнит-тесты: `CDNManager` — persistent targetPath в `avatars/`, cache-hit миграция
  media→avatars, `cachedFile`/`evict` с persistent. (commit 35c193a)
- [x] 6. Прекоммиты (`dart format lib`, `flutter analyze`, `flutter test`), регенерация
  `INDEX.md` (`scripts/gen-plan-index.sh`) перед docs-коммитами.
  Сделано 29.11: `dart format lib` — без изменений, `flutter analyze` — чисто,
  `flutter test` — 1518 пройдены, 5 skipped; `INDEX.md` перегенерирован (docs-коммит — этот).

## Тестирование

- [🤖] `dart format lib` (без изменений), `flutter analyze` — чисто,
  `flutter test` — зелёные (1518 passed / 5 skipped).
- [🤖] Юнит-тесты: миграция 55 (колонка, дефолт — через реальные миграции в
  `data_usage_test`), persistent-пути `CDNManager`, миграция cache-hit media→avatars,
  `evict` persistent-строк — `test/cdn/cdn_manager_test.dart` (3 новых теста).
- [ ] Ревью качества кода через Kimi (`task review` — `kimi -p`): найденные
  проблемы исправлены или отклонены с обоснованием.
- [ ] e2e (устройства/эмуляторы; `cmd/testpeer` сервера как «второй телефон»):
  залогиниться на двух устройствах, дождаться аватаров; на iOS-симуляторе удалить содержимое
  `<app>/Library/Caches` (симуляция системной чистки), перезапустить приложение — аватары в
  списке чатов, навбаре чата, профиле и группах на месте без блюра; медиа сообщений
  перекачивается при открытии чата (без регрессии); во время докачки входящие сообщения не
  задерживаются.
- [ ] Пользовательская приёмка: на реальном iPhone воспроизвести сценарий из видео
  (долго не открывать приложение → открыть и вернуться на список чатов): аватары сразу
  видны; Cupertino и Material-варианты, offline-поведение (без сети аватары из data-каталога
  показываются, блюр только пока файл реально качается).

## Открытые вопросы

Нет — все вопросы, влияющие на реализацию, закрыты до первого шага-кода
(AskUserQuestion, 2026-11-29): подход — «хранить вне кэша (миграция)», охват — «все аватары»,
PROFILE — «waitAvatar: false».
