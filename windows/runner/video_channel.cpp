#include "video_channel.h"

#include <flutter/standard_method_codec.h>

#include <mfapi.h>
#include <objbase.h>

#include <cstdio>
#include <utility>

#include "channel_args.h"
#include "utils.h"
#include "video_prepare.h"

namespace {

using channel_args::Arg;
using channel_args::IntArg;
using channel_args::TextArg;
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

// COM и Media Foundation на рабочем потоке — на время одной задачи.
class MediaScope {
 public:
  MediaScope() {
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    MFStartup(MF_VERSION, MFSTARTUP_FULL);
  }
  ~MediaScope() {
    MFShutdown();
    CoUninitialize();
  }
  MediaScope(const MediaScope&) = delete;
  MediaScope& operator=(const MediaScope&) = delete;
};

// Ответ в Dart с рабочего потока: задача уходит в очередь, окну — сигнал;
// ответ вызывает HandleMessage на потоке платформы. Окна уже нет — задача
// остаётся в очереди и уходит вместе с ней.
class Reply {
 public:
  Reply(const std::shared_ptr<VideoChannel::Tasks>& tasks, HWND window,
        UINT message, std::unique_ptr<Result> result)
      : tasks_(tasks),
        window_(window),
        message_(message),
        result_(std::make_shared<std::unique_ptr<Result>>(std::move(result))) {}
  Reply(const Reply&) = default;

  void Value(EncodableValue value) const {
    Post([result = result_, value = std::move(value)]() mutable {
      (*result)->Success(std::move(value));
    });
  }

  void Error(const std::string& code, const std::string& message) const {
    Post([result = result_, code, message] { (*result)->Error(code, message); });
  }

 private:
  void Post(std::function<void()> task) const {
    {
      std::lock_guard<std::mutex> lock(tasks_->mutex);
      tasks_->queue.push_back(std::move(task));
    }
    PostMessageW(window_, message_, 0, 0);
  }

  std::shared_ptr<VideoChannel::Tasks> tasks_;
  HWND window_ = nullptr;
  UINT message_ = 0;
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
  std::function<void()> task;
  {
    std::lock_guard<std::mutex> lock(tasks_->mutex);
    // Чужое сообщение с тем же номером.
    if (tasks_->queue.empty()) {
      return true;
    }
    task = std::move(tasks_->queue.front());
    tasks_->queue.pop_front();
  }
  task();
  return true;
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
    Reply reply(tasks_, window_, message_, std::move(result));
    // Строки вызова живут, пока работает Handle: в поток уходят копии.
    const std::string path_text = *path;
    const std::wstring file = TextArg(args, "path");
    const std::wstring thumb = TextArg(args, "thumb");
    const int64_t thumb_side = IntArg(args, "thumbSide");
    const int64_t thumb_at_ms = IntArg(args, "thumbAtMs");
    Run([reply, file, thumb, thumb_side, thumb_at_ms, path_text] {
      MediaScope media;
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
        // пользователю, см. prepareChatVideo).
        if (info.thumb_error.empty()) {
          map.emplace(EncodableValue("thumb"), EncodableValue(path_text));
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
    Reply reply(tasks_, window_, message_, std::move(result));
    const std::wstring file = TextArg(args, "path");
    const std::wstring prefix = TextArg(args, "prefix");
    const int64_t count = IntArg(args, "count");
    const int64_t side = IntArg(args, "side");
    Run([reply, file, prefix, count, side] {
      MediaScope media;
      const std::vector<std::wstring> files =
          video_prepare::ReadFrames(file, count, side, prefix);
      EncodableList list;
      for (const std::wstring& name : files) {
        list.emplace_back(EncodableValue(Utf8FromUtf16(name.c_str())));
      }
      reply.Value(EncodableValue(std::move(list)));
    });
  } else if (method == "compress") {
    // Сжатие — шаг 16: честный отказ (ошибка подготовки не молчит — Dart
    // сообщит пользователю, chat_common.dart).
    result->Error("unsupported", "Video compression is not available yet");
  } else if (method == "cancel") {
    result->Success();
  } else {
    result->NotImplemented();
  }
}
