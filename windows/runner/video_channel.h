#ifndef RUNNER_VIDEO_CHANNEL_H_
#define RUNNER_VIDEO_CHANNEL_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <atomic>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

// Канал `net.iperon.messenger/video` (lib/chats/video_prepare.dart): свойства
// видео и кадр-превью (`info`), кадры для ленты редактора (`frames`), сжатие
// (`compress` с событиями `progress` и `cancel`). Зеркало —
// ios/Runner/VideoCompressor.swift (тот же файл в macOS-приложении) и
// android/.../VideoCompressor.kt.
//
// Файл читает Media Foundation на рабочем потоке; ответ Dart возвращается на
// поток платформы через очередь и сообщение окна — как события тостов в
// DesktopChannel.
class VideoChannel {
 public:
  VideoChannel(flutter::BinaryMessenger* messenger, HWND window);
  ~VideoChannel();
  VideoChannel(const VideoChannel&) = delete;
  VideoChannel& operator=(const VideoChannel&) = delete;

  // Сообщение окна «рабочий поток ответил»: очередь разбирается и ответ уходит
  // в Dart на потоке платформы. true — сообщение обработано.
  bool HandleMessage(UINT message, LPARAM lparam);

  // Очередь ответов рабочих потоков — общая у канала и его потоков: канал
  // может закрыться раньше, чем поток ответит.
  struct Tasks {
    std::mutex mutex;
    std::deque<std::function<void()>> queue;
  };

 private:
  // Выполнить [work] на рабочем потоке.
  void Run(std::function<void()> work);

  void Handle(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  flutter::MethodChannel<flutter::EncodableValue> channel_;
  HWND window_ = nullptr;
  UINT message_ = 0;
  std::shared_ptr<Tasks> tasks_;

  // Идущие задачи сжатия по идентификатору: `cancel` ставит флаг, рабочий
  // поток замечает его между кадрами. Запись убирается по завершении задачи.
  std::mutex jobs_mutex_;
  std::map<std::string, std::shared_ptr<std::atomic<bool>>> jobs_;

  struct Worker {
    std::thread thread;
    std::shared_ptr<std::atomic<bool>> done;
  };

  // Рабочие потоки: закончившие убираются при следующем запросе, остальные
  // завершаются при закрытии канала.
  std::mutex workers_mutex_;
  bool stopping_ = false;
  std::vector<Worker> workers_;
};

#endif  // RUNNER_VIDEO_CHANNEL_H_
