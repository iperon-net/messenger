#include "video_channel.h"

#include <flutter/standard_method_codec.h>

#include <mfapi.h>
#include <objbase.h>

#include <cstdio>
#include <utility>

#include "channel_args.h"
#include "utils.h"
#include "video_compressor.h"
#include "video_prepare.h"

namespace {

using channel_args::Arg;
using channel_args::DoubleListArg;
using channel_args::Flag;
using channel_args::IntArg;
using channel_args::TextArg;
using channel_args::TextListArg;
using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;
using Result = flutter::MethodResult<EncodableValue>;

constexpr char kChannelName[] = "net.iperon.messenger/video";

std::string Hex(HRESULT value) {
  char text[16];
  std::snprintf(text, sizeof(text), "0x%08X",
                static_cast<unsigned int>(value));
  return text;
}

// COM и Media Foundation на рабочем потоке — на время одной задачи. Завершение
// — парное: только после успешной инициализации (S_FALSE у CoInitializeEx —
// «уже было», завершать всё равно нужно).
class MediaScope {
 public:
  MediaScope() {
    com_ = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    mf_ = SUCCEEDED(com_) ? MFStartup(MF_VERSION, MFSTARTUP_FULL) : E_FAIL;
  }
  ~MediaScope() {
    if (SUCCEEDED(mf_)) {
      MFShutdown();
    }
    if (SUCCEEDED(com_)) {
      CoUninitialize();
    }
  }
  MediaScope(const MediaScope&) = delete;
  MediaScope& operator=(const MediaScope&) = delete;

  bool ready() const { return SUCCEEDED(com_) && SUCCEEDED(mf_); }

 private:
  HRESULT com_ = E_FAIL;
  HRESULT mf_ = E_FAIL;
};

// Задача на поток платформы: очередь + сигнал окну; разбирает HandleMessage.
// Окна уже нет — задача остаётся в очереди и уходит вместе с ней.
class Dispatcher {
 public:
  Dispatcher(std::shared_ptr<VideoChannel::Tasks> tasks, HWND window, UINT message)
      : tasks_(std::move(tasks)), window_(window), message_(message) {}

  void Post(std::function<void()> task) const {
    {
      std::lock_guard<std::mutex> lock(tasks_->mutex);
      tasks_->queue.push_back(std::move(task));
    }
    // Не отправилось (очередь сообщений окна полна) — задача ждёт следующего
    // успешного сигнала: одно сообщение разбирает всю очередь.
    if (!PostMessageW(window_, message_, 0, 0)) {
      std::fprintf(stderr, "video channel: PostMessage failed, %lu\n", GetLastError());
    }
  }

 private:
  std::shared_ptr<VideoChannel::Tasks> tasks_;
  HWND window_ = nullptr;
  UINT message_ = 0;
};

// Ответ в Dart с рабочего потока.
class Reply {
 public:
  Reply(const Dispatcher& dispatcher, std::unique_ptr<Result> result)
      : dispatcher_(dispatcher),
        result_(std::make_shared<std::unique_ptr<Result>>(std::move(result))) {}

  void Value(EncodableValue value) const {
    dispatcher_.Post([result = result_, value = std::move(value)]() mutable {
      (*result)->Success(std::move(value));
    });
  }

  void Error(const std::string& code, const std::string& message) const {
    dispatcher_.Post([result = result_, code, message] { (*result)->Error(code, message); });
  }

 private:
  Dispatcher dispatcher_;
  std::shared_ptr<std::unique_ptr<Result>> result_;
};

}  // namespace

VideoChannel::VideoChannel(flutter::BinaryMessenger* messenger, HWND window)
    : channel_(messenger,
               kChannelName,
               &flutter::StandardMethodCodec::GetInstance()),
      window_(window),
      tasks_(std::make_shared<Tasks>()) {
  message_ = RegisterWindowMessageW(L"Iperon.VideoChannel");
  channel_.SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<Result> result) { Handle(call, std::move(result)); });
}

VideoChannel::~VideoChannel() {
  {
    std::lock_guard<std::mutex> lock(workers_mutex_);
    stopping_ = true;
  }
  // Идущие сжатия — отменить до join: иначе закрытие окна ждало бы конца
  // перекодирования (минуты), а cancel из Dart уже не придёт.
  {
    std::lock_guard<std::mutex> lock(jobs_mutex_);
    for (auto& job : jobs_) {
      job.second->store(true);
    }
  }
  for (Worker& worker : workers_) {
    if (worker.thread.joinable()) {
      worker.thread.join();
    }
  }
}

void VideoChannel::Run(std::function<void()> work) {
  std::lock_guard<std::mutex> lock(workers_mutex_);
  if (stopping_) {
    // Канал закрывается: [work] вместе с ответом в нём уходит молча.
    return;
  }
  // Закончившие потоки — joining мгновенно; вектор не растёт.
  for (auto it = workers_.begin(); it != workers_.end();) {
    if (it->done->load()) {
      it->thread.join();
      it = workers_.erase(it);
    } else {
      ++it;
    }
  }
  Worker worker;
  worker.done = std::make_shared<std::atomic<bool>>(false);
  worker.thread = std::thread([done = worker.done, work = std::move(work)]() {
    work();
    done->store(true);
  });
  workers_.push_back(std::move(worker));
}

bool VideoChannel::HandleMessage(UINT message, LPARAM lparam) {
  if (message_ == 0 || message != message_) {
    return false;
  }
  // Одно сообщение разбирает всю очередь: задач может быть больше, чем
  // дошедших сигналов (PostMessage не обязана удаваться).
  for (;;) {
    std::function<void()> task;
    {
      std::lock_guard<std::mutex> lock(tasks_->mutex);
      if (tasks_->queue.empty()) {
        return true;
      }
      task = std::move(tasks_->queue.front());
      tasks_->queue.pop_front();
    }
    task();
  }
}

void VideoChannel::Handle(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<Result> result) {
  const std::string& method = call.method_name();
  const EncodableMap* args = nullptr;
  if (call.arguments() != nullptr) {
    args = std::get_if<EncodableMap>(call.arguments());
  }
  const std::string* path = Arg<std::string>(args, "path");

  if (method == "info") {
    if (path == nullptr) {
      result->Error("args", "path");
      return;
    }
    Reply reply(Dispatcher(tasks_, window_, message_), std::move(result));
    const std::wstring file = TextArg(args, "path");
    const std::wstring thumb = TextArg(args, "thumb");
    const int64_t thumb_side = IntArg(args, "thumbSide");
    const int64_t thumb_at_ms = IntArg(args, "thumbAtMs");
    Run([reply, file, thumb, thumb_side, thumb_at_ms] {
      MediaScope media;
      if (!media.ready()) {
        reply.Error("unavailable", "media foundation");
        return;
      }
      video_prepare::Info info;
      HRESULT error = S_OK;
      if (!video_prepare::ReadInfo(file, thumb, thumb_side, thumb_at_ms,
                                   &info, &error)) {
        reply.Error("read", Hex(error));
        return;
      }
      EncodableMap map;
      map.emplace(EncodableValue("width"),
                  EncodableValue(static_cast<int32_t>(info.info.width)));
      map.emplace(EncodableValue("height"),
                  EncodableValue(static_cast<int32_t>(info.info.height)));
      map.emplace(EncodableValue("durationMs"),
                  EncodableValue(info.info.duration_ms));
      map.emplace(EncodableValue("bitrate"), EncodableValue(info.info.bitrate));
      map.emplace(EncodableValue("fps"), EncodableValue(info.info.fps));
      if (!thumb.empty()) {
        // Кадр не записался — Dart узнаёт почему (нет декодера — сообщение
        // пользователю, см. prepareChatVideo). Записался — его путь, как на
        // iOS (путь исходника здесь означал бы видео вместо обложки).
        if (info.thumb_error.empty()) {
          map.emplace(EncodableValue("thumb"), EncodableValue(Utf8FromUtf16(thumb.c_str())));
        } else {
          map.emplace(EncodableValue("thumbError"),
                      EncodableValue(info.thumb_error));
        }
      }
      if (!info.info.codec.empty()) {
        map.emplace(EncodableValue("codec"), EncodableValue(info.info.codec));
      }
      reply.Value(EncodableValue(std::move(map)));
    });
  } else if (method == "frames") {
    if (path == nullptr) {
      result->Error("args", "path");
      return;
    }
    Reply reply(Dispatcher(tasks_, window_, message_), std::move(result));
    const std::wstring file = TextArg(args, "path");
    const std::wstring prefix = TextArg(args, "prefix");
    const int64_t count = IntArg(args, "count");
    const int64_t side = IntArg(args, "side");
    Run([reply, file, prefix, count, side] {
      MediaScope media;
      if (!media.ready()) {
        reply.Error("unavailable", "media foundation");
        return;
      }
      const std::vector<std::wstring> files =
          video_prepare::ReadFrames(file, count, side, prefix);
      EncodableList list;
      for (const std::wstring& name : files) {
        list.emplace_back(EncodableValue(Utf8FromUtf16(name.c_str())));
      }
      reply.Value(EncodableValue(std::move(list)));
    });
  } else if (method == "compress") {
    if (path == nullptr) {
      result->Error("args", "path");
      return;
    }
    // HEVC здесь не кодируют (Windows): Dart и не просит; просили бы — честный
    // отказ, Dart перейдёт на H.264.
    const std::string* codec = Arg<std::string>(args, "codec");
    if (codec != nullptr && *codec != "h264") {
      result->Error("unsupported", "HEVC encoding is not available");
      return;
    }
    const std::string* id = Arg<std::string>(args, "id");
    const std::string id_text = id != nullptr ? *id : std::string();
    const Dispatcher dispatcher(tasks_, window_, message_);
    Reply reply(dispatcher, std::move(result));
    // Отмена — флаг, который рабочий поток проверяет между кадрами.
    const std::shared_ptr<std::atomic<bool>> cancelled =
        std::make_shared<std::atomic<bool>>(false);
    if (!id_text.empty()) {
      std::lock_guard<std::mutex> lock(jobs_mutex_);
      jobs_[id_text] = cancelled;
    }
    // Событие progress {id, progress} в Dart — на потоке платформы.
    const auto progress = [dispatcher, id_text,
                           channel = &channel_](double value) {
      dispatcher.Post([channel, id_text, value] {
        EncodableMap event;
        event.emplace(EncodableValue("id"), EncodableValue(id_text));
        event.emplace(EncodableValue("progress"), EncodableValue(value));
        channel->InvokeMethod("progress", std::make_unique<EncodableValue>(std::move(event)));
      });
    };
    video_compressor::Options options;
    options.out = TextArg(args, "out");
    options.short_side = IntArg(args, "shortSide");
    options.bitrate = IntArg(args, "bitrate");
    options.max_fps = IntArg(args, "maxFps");
    options.start_ms = IntArg(args, "startMs");
    options.end_ms = IntArg(args, "endMs");
    options.mute = Flag(args, "mute");
    options.crop = DoubleListArg(args, "crop");
    options.rotation = IntArg(args, "rotation");
    options.mirror = Flag(args, "mirror");
    const std::wstring file = TextArg(args, "path");
    const std::vector<std::wstring> join = TextListArg(args, "join");
    Run([this, reply, dispatcher, cancelled, progress, file, join, options, id_text] {
      MediaScope media;
      if (!media.ready()) {
        reply.Error("unavailable", "media foundation");
        return;
      }
      std::string error;
      std::string detail;
      const bool done = video_compressor::Compress(file, join, options, *cancelled,
                                                   progress, &error, &detail);
      // Запись задачи — прочь: поздняя отмена уже никого не найдёт. Только
      // своя: id мог занять новый compress, его запись не трогаем.
      if (!id_text.empty()) {
        dispatcher.Post([this, id_text, cancelled] {
          std::lock_guard<std::mutex> lock(jobs_mutex_);
          const auto job = jobs_.find(id_text);
          if (job != jobs_.end() && job->second == cancelled) {
            jobs_.erase(job);
          }
        });
      }
      if (!done) {
        reply.Error(error, detail);
        return;
      }
      reply.Value(EncodableValue(Utf8FromUtf16(options.out.c_str())));
    });
  } else if (method == "cancel") {
    const std::string* id = Arg<std::string>(args, "id");
    if (id != nullptr) {
      std::shared_ptr<std::atomic<bool>> cancelled;
      {
        std::lock_guard<std::mutex> lock(jobs_mutex_);
        const auto job = jobs_.find(*id);
        if (job != jobs_.end()) {
          cancelled = job->second;
        }
      }
      if (cancelled != nullptr) {
        cancelled->store(true);
      }
    }
    // Сам compress ответит «cancelled», когда остановится.
    result->Success();
  } else {
    result->NotImplemented();
  }
}
