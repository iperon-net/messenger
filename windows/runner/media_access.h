#ifndef RUNNER_MEDIA_ACCESS_H_
#define RUNNER_MEDIA_ACCESS_H_

namespace media_access {

// Доступ приложения к микрофону или камере по данным системы.
enum class Access {
  kAllowed,         // разрешено
  kPromptRequired,  // система спросит пользователя при первом обращении
  kDenied,          // запрещено пользователем или политикой — включить можно
                    // только в «Параметры → Конфиденциальность и безопасность»
  kUnknown,         // спросить не удалось (Windows без AppCapability, сбой):
                    // у классического приложения доступ по умолчанию есть
};

// Спрашивает систему о доступе текущего процесса (AppCapability: CheckAccess)
// к микрофону ([microphone]) или камере. [raw_status], если задан, — числовой
// ответ системы (AppCapabilityAccessStatus) для диагностики: -1 — спросить не
// удалось.
Access Check(bool microphone, int* raw_status = nullptr);

}  // namespace media_access

#endif  // RUNNER_MEDIA_ACCESS_H_
