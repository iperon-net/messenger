#ifndef RUNNER_APP_USER_MODEL_ID_H_
#define RUNNER_APP_USER_MODEL_ID_H_

// AppUserModelID — идентичность приложения для Windows (тот же идентификатор,
// что bundle id macOS). Без него панель задач и уведомления не связывают окно с
// приложением; ярлык «Пуска» установщика несёт тот же AUMID
// (windows/installer/Iperon.iss).
constexpr wchar_t kAppUserModelId[] = L"net.iperon.messenger";

#endif  // RUNNER_APP_USER_MODEL_ID_H_
