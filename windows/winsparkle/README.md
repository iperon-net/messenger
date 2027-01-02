# WinSparkle 0.9.4 (x64)

Автообновление Windows-клиента (docs/plans/39-windows-client.md, шаг 17):
готовые двоичные файлы официального релиза, без изменений. Использует
`windows/runner/app_updater.cpp`: DLL подгружается с задержкой (`/DELAYLOAD`),
`WinSparkle.lib` — библиотека импорта для неё, заголовки — как `SYSTEM`
(в шаблонной сборке `/W4 /WX`, а сторонние предупреждения не наши).

| Файл | SHA-256 |
| --- | --- |
| `bin-x64/WinSparkle.dll` | `9b43b1c16ee39fb9a91b5bd75138767898779510e0836be2919250607cdbe8ab` |
| `bin-x64/WinSparkle.lib` | `55cedd7152df575d6c521661908b52a6d188c89d9967d69560d7106ddbf5715b` |
| `include/winsparkle.h` | `68bc74f82300361af00a5080b254c7e2f3a3af7ad6e98546751f9e090b9c1d22` |
| `include/winsparkle-version.h` | `f5736ddbf4f1248b27457f4986b14306feefda40ad3ffb6e3d6435aad76ce1fb` |

Источник: <https://github.com/vslavik/winsparkle/releases/tag/v0.9.4> — архив
`WinSparkle-0.9.4.zip`, SHA-256
`6037df37fc263bd1650a1c4949681a9d40ffe991d01f35892a406cb5d103c976`
(каталоги `x64/Release` и `include`). DLL подписи Authenticode не имеет — так
выпускается; подлинность — по хешам архива и файлов выше. Лицензия MIT
(`COPYING`), парсер XML внутри — Expat (`COPYING.expat`).

Каталог назван `bin-x64`, а не `x64`: `windows/.gitignore` не замечает
каталогов сборки `x64/`. Файлы лежат байт в байт, как в архиве (`.gitattributes`,
`* -text`): хеши таблицы сверяются с файлами релиза.

## Обновление

1. Скачать архив нового релиза с той же страницы, сверить хеши файлов с
   каталогами `x64/Release` и `include` архива.
2. Заменить файлы здесь и в таблице; `WIN_SPARKLE_VERSION_*` — в
   `include/winsparkle-version.h`.
3. `scripts/windows_laptop/harness/build.sh` собирает харнесс обновителя с этой
   DLL — прогнать сценарий ноутбука (шаг 17 плана).
4. Ключ подписи — свой (`WINSPARKLE_ED_PRIVATE_KEY` в секретах CI, открытый —
   в `app_updater.cpp`); версия WinSparkle на него не влияет.
