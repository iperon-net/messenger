cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME} WIN32
  "app_updater.cpp"
  "audio_output.cpp"
  "badge_icon.cpp"
  "desktop_channel.cpp"
  "flutter_window.cpp"
  "launch_at_login.cpp"
  "main.cpp"
  "media_access.cpp"
  "settings.cpp"
  "toast_notifier.cpp"
  "tray_icon.cpp"
  "update_appcast.cpp"
  "update_client.cpp"
  "utils.cpp"
  "video_channel.cpp"
  "video_compressor.cpp"
  "video_jpeg.cpp"
  "video_prepare.cpp"
  "video_reader.cpp"
  "win32_window.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
  "Runner.rc"
  "runner.exe.manifest"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Числовая версия PE: каждая часть ≤ 65535. Общий номер сборки — N×100+попытка
# (scripts/build_number.sh) — не влезает с v0.0.655, поэтому четвёртая часть —
# только попытка (N и так стоит в patch). Строковая версия X.Y.Z+<общий номер>
# остаётся целиком — её читает package_info_plus.
if(FLUTTER_VERSION_BUILD MATCHES "^[0-9]+$")
  math(EXPR VERSION_BUILD_PART "${FLUTTER_VERSION_BUILD} % 100")
else()
  set(VERSION_BUILD_PART 0)
endif()
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD_PART=${VERSION_BUILD_PART}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib")
# SetCurrentProcessExplicitAppUserModelID (main.cpp), «Показать в Проводнике»
# (desktop_channel.cpp).
target_link_libraries(${BINARY_NAME} PRIVATE "shell32.lib")
# Настройки в реестре (settings.cpp).
target_link_libraries(${BINARY_NAME} PRIVATE "advapi32.lib")
# Бейдж на кнопке панели задач (badge_icon.cpp — отрисовка, tray_icon.cpp —
# ITaskbarList3: GUID интерфейсов из uuid.lib).
target_link_libraries(${BINARY_NAME} PRIVATE "gdiplus.lib")
target_link_libraries(${BINARY_NAME} PRIVATE "uuid.lib")
# Уведомления (toast_notifier.cpp): активация классов WinRT, HSTRING.
target_link_libraries(${BINARY_NAME} PRIVATE "runtimeobject.lib")
# Видео перед отправкой (video_reader.cpp, video_prepare.cpp): Media Foundation;
# GUID медиатипов — mfuuid.
target_link_libraries(${BINARY_NAME} PRIVATE "mfplat.lib")
target_link_libraries(${BINARY_NAME} PRIVATE "mfreadwrite.lib")
target_link_libraries(${BINARY_NAME} PRIVATE "mfuuid.lib")
# Кадры в JPEG (video_jpeg.cpp) и COM (video_channel.cpp); VariantInit — oleaut32.
target_link_libraries(${BINARY_NAME} PRIVATE "windowscodecs.lib")
target_link_libraries(${BINARY_NAME} PRIVATE "ole32.lib")
target_link_libraries(${BINARY_NAME} PRIVATE "oleaut32.lib")
# Динамики звонка (audio_output.cpp): Media Foundation читает WAV рингтона,
# WASAPI перечисляет устройства и играет через выбранное. GUID интерфейсов и
# ключ свойства имени — определениями в самом файле (initguid.h), библиотека
# устройств не нужна.
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")
# Автообновление (app_updater.cpp, update_client.cpp, update_appcast.cpp):
# WinSparkle из windows/winsparkle — готовая DLL официального релиза, заголовки
# как SYSTEM (в этой сборке /W4 /WX, а предупреждения в чужом заголовке — не
# наши). DLL подгружается с задержкой (/DELAYLOAD): без неё приложение работает,
# обновлений просто нет. update_appcast.cpp читает appcast XmlLite'ом и качает
# его WinHTTP'ом (тихая проверка версии для «Общих»). Саму DLL перед первым
# вызовом загружает update_client.cpp — полным путём рядом с exe, отложенные
# импорты находят уже загруженный модуль.
target_include_directories(${BINARY_NAME} SYSTEM PRIVATE "${CMAKE_SOURCE_DIR}/winsparkle/include")
target_link_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}/winsparkle/bin-x64")
target_link_libraries(${BINARY_NAME} PRIVATE "delayimp.lib" "xmllite.lib" "winhttp.lib")
target_link_options(${BINARY_NAME} PRIVATE "/DELAYLOAD:WinSparkle.dll")

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)
