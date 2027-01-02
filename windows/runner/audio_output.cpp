#include "audio_output.h"

// GUID интерфейсов и ключи свойств устройств (PKEY_Device_FriendlyName)
// попадают сюда определениями (selectany), а не extern из библиотек:
// initguid.h обязан идти до заголовков, где они объявлены. DEFINE_PROPERTYKEY
// (propkeydef.h) — до functiondiscoverykeys_devpkey.h: в Windows SDK тот её
// сам не подключает (в mingw-w64 подключает — поэтому синтаксическая проверка
// этот порядок не ловит).
#include <initguid.h>

#include <windows.h>

#include <audioclient.h>
#include <audiopolicy.h>
#include <endpointvolume.h>
#include <propkeydef.h>
#include <functiondiscoverykeys_devpkey.h>
#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <mfobjects.h>
#include <mfreadwrite.h>
#include <mmdeviceapi.h>
#include <objbase.h>
#include <propidl.h>
#include <wrl/client.h>

#include <algorithm>
#include <cstring>
#include <cwchar>

namespace audio_output {

// Отчёт рабочего потока — под своей блокировкой (общая с [Player::mutex_] не
// годится: платформа держит её, дожидаясь поток в Stop): ошибка открытия и
// итог игры. Читают [Player::last_error], [Player::last_play] и харнесс.
struct ErrorSlot {
  mutable std::mutex mutex;
  std::wstring error;
  std::wstring play;

  void SetError(const std::wstring& value) {
    std::lock_guard<std::mutex> lock(mutex);
    error = value;
  }

  void SetPlay(const std::wstring& value) {
    std::lock_guard<std::mutex> lock(mutex);
    play = value;
  }

  std::wstring GetError() const {
    std::lock_guard<std::mutex> lock(mutex);
    return error;
  }

  std::wstring GetPlay() const {
    std::lock_guard<std::mutex> lock(mutex);
    return play;
  }

  void Clear() {
    std::lock_guard<std::mutex> lock(mutex);
    error.clear();
    play.clear();
  }
};

namespace {

using Microsoft::WRL::ComPtr;

// Константы читателя в Windows SDK — значения отрицательного перечисления
// (0xFFFFFFFD): без явного приведения MSVC /W4 отказывает (C4245).
constexpr DWORD kAudioStream = static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM);
constexpr DWORD kAllStreams = static_cast<DWORD>(MF_SOURCE_READER_ALL_STREAMS);

// Буфер вывода — 100 мс (единицы по 100 нс): задержка рингтону и проверке
// динамика не важна, а запас не даёт буферу пересохнуть, если поток проснулся
// позже (Sleep ждёт до 15 мс).
constexpr REFERENCE_TIME kBufferDuration = 1000000;

// Пауза потока, когда буфер полон или файл доигрывает: за неё движок
// освобождает место, а остановка ([Player::Stop]) остаётся быстрой.
constexpr DWORD kIdleSleepMs = 5;

// AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM и
// AUDCLNT_STREAMFLAGS_SRC_DEFAULT_QUALITY_FLAGS (audioclient.h): движок сам
// приводит наш PCM к формату устройства — 44,1 кГц
// файла в 48 кГц, моно в стерео. В mingw-w64 второй зовётся без «_FLAGS» на
// конце (audiosessiontypes.h) — значения в обоих заголовках одни и те же.
#ifdef AUDCLNT_STREAMFLAGS_SRC_DEFAULT_QUALITY_FLAGS
constexpr DWORD kSrcDefaultQuality = AUDCLNT_STREAMFLAGS_SRC_DEFAULT_QUALITY_FLAGS;
#else
constexpr DWORD kSrcDefaultQuality = AUDCLNT_STREAMFLAGS_SRC_DEFAULT_QUALITY;
#endif
constexpr DWORD kAutoConvertPcm = AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM;
static_assert(kAutoConvertPcm == 0x80000000 && kSrcDefaultQuality == 0x08000000,
              "audioclient.h: stream flag values changed");

std::wstring Failure(const wchar_t* what, HRESULT value) {
  wchar_t text[160];
  std::swprintf(text, static_cast<size_t>(sizeof(text) / sizeof(text[0])),
                L"%ls failed (0x%08X)", what,
                static_cast<unsigned int>(value));
  return text;
}

// COM и Media Foundation на рабочем потоке — на время одной игры (как
// MediaScope в video_channel.cpp). Завершение — парное: только после успешной
// инициализации.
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

ComPtr<IMMDeviceEnumerator> Enumerator() {
  ComPtr<IMMDeviceEnumerator> enumerator;
  CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                   IID_PPV_ARGS(&enumerator));
  return enumerator;
}

// Устройство по [id] (строка конечной точки); пусто — по умолчанию для связи:
// в него играет WebRTC, пока не выбран динамик.
ComPtr<IMMDevice> DeviceById(IMMDeviceEnumerator* enumerator,
                             const std::wstring& id) {
  ComPtr<IMMDevice> device;
  const HRESULT result =
      id.empty()
          ? enumerator->GetDefaultAudioEndpoint(eRender, eCommunications, &device)
          : enumerator->GetDevice(id.c_str(), &device);
  return SUCCEEDED(result) ? device : ComPtr<IMMDevice>();
}

// PKEY_Device_FriendlyName — то самое имя, что WebRTC отдаёт как label
// устройства.
std::wstring FriendlyName(IMMDevice* device) {
  std::wstring name;
  ComPtr<IPropertyStore> properties;
  PROPVARIANT value;
  PropVariantInit(&value);
  if (SUCCEEDED(device->OpenPropertyStore(STGM_READ, &properties)) &&
      properties != nullptr &&
      SUCCEEDED(properties->GetValue(PKEY_Device_FriendlyName, &value)) &&
      value.vt == VT_LPWSTR && value.pwszVal != nullptr) {
    name = value.pwszVal;
  }
  PropVariantClear(&value);
  return name;
}

// Несжатый звук из файла (читатель Media Foundation): PCM, какой дал читатель
// (8, 16 или 32 бита) — общий режим WASAPI принимает его в любом устройстве
// (движок приводит к своему формату, см. [kAutoConvertPcm]). [stop] — игру
// закрыли, пока читалось: дальше не читать. Не больше [kMaxDecodedBytes] —
// файл сюда приходит любой длины, а память одна.
constexpr size_t kMaxDecodedBytes = 64 * 1024 * 1024;

bool DecodePcm(const std::wstring& path, std::vector<uint8_t>* pcm,
               WAVEFORMATEX* format, const std::atomic<bool>& stop,
               const std::shared_ptr<ErrorSlot>& error) {
  ComPtr<IMFSourceReader> reader;
  HRESULT result = MFCreateSourceReaderFromURL(path.c_str(), nullptr, &reader);
  if (FAILED(result)) {
    error->SetError(Failure(L"MFCreateSourceReaderFromURL", result));
    return false;
  }
  reader->SetStreamSelection(kAllStreams, FALSE);
  result = reader->SetStreamSelection(kAudioStream, TRUE);
  if (FAILED(result)) {
    error->SetError(Failure(L"IMFSourceReader::SetStreamSelection", result));
    return false;
  }
  ComPtr<IMFMediaType> requested;
  result = MFCreateMediaType(&requested);
  if (SUCCEEDED(result)) {
    result = requested->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Audio);
  }
  if (SUCCEEDED(result)) {
    result = requested->SetGUID(MF_MT_SUBTYPE, MFAudioFormat_PCM);
  }
  if (FAILED(result)) {
    error->SetError(Failure(L"MFCreateMediaType", result));
    return false;
  }
  result = reader->SetCurrentMediaType(kAudioStream, nullptr, requested.Get());
  if (FAILED(result)) {
    error->SetError(Failure(L"IMFSourceReader::SetCurrentMediaType", result));
    return false;
  }
  ComPtr<IMFMediaType> actual;
  result = reader->GetCurrentMediaType(kAudioStream, &actual);
  if (FAILED(result)) {
    error->SetError(Failure(L"IMFSourceReader::GetCurrentMediaType", result));
    return false;
  }
  UINT32 rate = 0;
  UINT32 channels = 0;
  UINT32 bits = 0;
  actual->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, &rate);
  actual->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, &channels);
  actual->GetUINT32(MF_MT_AUDIO_BITS_PER_SAMPLE, &bits);
  // 24 бита в WAVE_FORMAT_PCM не бывает: в него пакуют 32-битные отсчёты.
  if (rate == 0 || channels == 0 ||
      (bits != 8 && bits != 16 && bits != 32)) {
    wchar_t text[96];
    std::swprintf(text, static_cast<size_t>(sizeof(text) / sizeof(text[0])),
                  L"unsupported PCM: %u Hz, %u channels, %u bits", rate,
                  channels, bits);
    error->SetError(text);
    return false;
  }
  format->wFormatTag = WAVE_FORMAT_PCM;
  format->nChannels = static_cast<WORD>(channels);
  format->nSamplesPerSec = rate;
  format->wBitsPerSample = static_cast<WORD>(bits);
  format->nBlockAlign = static_cast<WORD>(channels * bits / 8);
  format->nAvgBytesPerSec = rate * format->nBlockAlign;
  format->cbSize = 0;

  for (;;) {
    // Stop() ждёт поток: чтение длинного файла не держит его.
    if (stop.load()) {
      return false;
    }
    DWORD flags = 0;
    ComPtr<IMFSample> sample;
    result = reader->ReadSample(kAudioStream, 0, nullptr, &flags, nullptr,
                                &sample);
    if (FAILED(result)) {
      error->SetError(Failure(L"IMFSourceReader::ReadSample", result));
      return false;
    }
    if ((flags & MF_SOURCE_READERF_ENDOFSTREAM) != 0) {
      break;
    }
    if (sample == nullptr) {
      continue;
    }
    ComPtr<IMFMediaBuffer> buffer;
    result = sample->GetBufferByIndex(0, &buffer);
    if (FAILED(result)) {
      error->SetError(Failure(L"IMFSample::GetBufferByIndex", result));
      return false;
    }
    BYTE* data = nullptr;
    DWORD length = 0;
    result = buffer->Lock(&data, nullptr, &length);
    if (FAILED(result) || data == nullptr) {
      error->SetError(Failure(L"IMFMediaBuffer::Lock", FAILED(result) ? result : E_POINTER));
      return false;
    }
    if (pcm->size() + length > kMaxDecodedBytes) {
      buffer->Unlock();
      error->SetError(L"file too long to decode");
      return false;
    }
    pcm->insert(pcm->end(), data, data + length);
    buffer->Unlock();
  }
  return true;
}

// Итог игры: сколько кадров ушло в устройство и прервали ли её ([stopped] —
// файл не доиграл до конца).
struct RenderResult {
  uint64_t frames = 0;
  bool stopped = false;
};

// Пишет [pcm] в устройство, пока не кончится ([loop] — сначала), или пока
// [stop] не станет true. Выходит, когда последняя порция прозвучала. Сбой
// запуска или записи буфера — в [failure]: устройство, не начавшее играть,
// иначе опрашивалось бы вечно с полным буфером тишины.
RenderResult Render(IAudioClient* client, IAudioRenderClient* render,
                    const std::vector<uint8_t>& pcm,
                    const WAVEFORMATEX& format, bool loop,
                    const std::atomic<bool>& stop, HRESULT* failure) {
  RenderResult result;
  *failure = S_OK;
  UINT32 buffer_frames = 0;
  if (FAILED(client->GetBufferSize(&buffer_frames)) || buffer_frames == 0) {
    *failure = MF_E_UNEXPECTED;
    return result;
  }
  const size_t frame_bytes = format.nBlockAlign;
  const size_t frames_in_file = frame_bytes > 0 ? pcm.size() / frame_bytes : 0;
  size_t offset = 0;
  bool finished = frames_in_file == 0;

  // Тишина вперёд: буфер полон до старта, поток не ждёт первого кадра.
  BYTE* silence = nullptr;
  *failure = render->GetBuffer(buffer_frames, &silence);
  if (FAILED(*failure)) {
    return result;
  }
  std::memset(silence, 0, static_cast<size_t>(buffer_frames) * frame_bytes);
  *failure = render->ReleaseBuffer(buffer_frames, AUDCLNT_BUFFERFLAGS_SILENT);
  if (SUCCEEDED(*failure)) {
    *failure = client->Start();
  }
  if (FAILED(*failure)) {
    return result;
  }

  while (!stop) {
    UINT32 padding = 0;
    if (FAILED(client->GetCurrentPadding(&padding)) || padding > buffer_frames) {
      *failure = MF_E_UNEXPECTED;
      break;
    }
    const UINT32 frames = buffer_frames - padding;
    if (frames == 0) {
      Sleep(kIdleSleepMs);
      continue;
    }
    BYTE* data = nullptr;
    *failure = render->GetBuffer(frames, &data);
    if (FAILED(*failure) || data == nullptr) {
      *failure = FAILED(*failure) ? *failure : E_POINTER;
      break;
    }
    UINT32 written = 0;
    while (written < frames && !finished) {
      size_t left = frames_in_file - offset / frame_bytes;
      if (left == 0) {
        // Файл кончился: по кругу — с начала (файла короче кадра не бывает),
        // иначе — тишина до конца порции.
        if (!loop) {
          finished = true;
          break;
        }
        offset = 0;
        left = frames_in_file;
      }
      const UINT32 chunk = static_cast<UINT32>(
          std::min<size_t>(left, static_cast<size_t>(frames - written)));
      std::memcpy(data + static_cast<size_t>(written) * frame_bytes,
                  pcm.data() + offset, static_cast<size_t>(chunk) * frame_bytes);
      offset += static_cast<size_t>(chunk) * frame_bytes;
      written += chunk;
    }
    if (written < frames) {
      std::memset(data + static_cast<size_t>(written) * frame_bytes, 0,
                  static_cast<size_t>(frames - written) * frame_bytes);
    }
    render->ReleaseBuffer(frames, written == 0 ? AUDCLNT_BUFFERFLAGS_SILENT : 0);
    result.frames += written;
    if (finished) {
      // Даём последней порции прозвучать.
      while (!stop && SUCCEEDED(client->GetCurrentPadding(&padding)) &&
             padding > 0) {
        Sleep(kIdleSleepMs);
      }
      break;
    }
  }
  client->Stop();
  result.stopped = !finished;
  return result;
}

// Рабочий поток одной игры: открыть файл и устройство, играть до конца или
// [stop]. Ошибка открытия — в [error].
void PlayThread(std::shared_ptr<std::atomic<bool>> stop,
                std::shared_ptr<ErrorSlot> error, std::wstring path,
                std::wstring device, bool loop) {
  MediaScope media;
  if (!media.ready()) {
    error->SetError(L"media foundation is unavailable");
    return;
  }
  std::vector<uint8_t> pcm;
  WAVEFORMATEX format{};
  if (!DecodePcm(path, &pcm, &format, *stop, error)) {
    return;
  }
  ComPtr<IMMDeviceEnumerator> enumerator = Enumerator();
  ComPtr<IMMDevice> endpoint =
      enumerator != nullptr ? DeviceById(enumerator.Get(), device)
                            : ComPtr<IMMDevice>();
  if (endpoint == nullptr && enumerator != nullptr && !device.empty()) {
    // Выбранного устройства больше нет (вынули гарнитуру): рингтон обязан
    // прозвучать — играем в устройство по умолчанию, а в отчёте — почему.
    endpoint = DeviceById(enumerator.Get(), std::wstring());
    if (endpoint != nullptr) {
      // Текст попадает в лог приложения: только ASCII — MSVC читает файл без
      // BOM в кодовой странице раннера, не-ASCII-текст превратился бы в мусор.
      error->SetError(L"audio output device not found: " + device +
                      L" (playing to the default one)");
    }
  }
  if (endpoint == nullptr) {
    error->SetError(L"audio output device not found: " + device);
    return;
  }
  ComPtr<IAudioClient> client;
  HRESULT result = endpoint->Activate(
      __uuidof(IAudioClient), CLSCTX_ALL, nullptr,
      reinterpret_cast<void**>(client.GetAddressOf()));
  if (FAILED(result)) {
    error->SetError(Failure(L"IMMDevice::Activate(IAudioClient)", result));
    return;
  }
  // Общий режим с автоматическим приведением: поток не подстраивается под
  // формат устройства.
  result = client->Initialize(AUDCLNT_SHAREMODE_SHARED,
                              kAutoConvertPcm | kSrcDefaultQuality,
                              kBufferDuration, 0, &format, nullptr);
  if (FAILED(result)) {
    error->SetError(Failure(L"IAudioClient::Initialize", result));
    return;
  }
  ComPtr<IAudioRenderClient> render;
  result = client->GetService(
      __uuidof(IAudioRenderClient),
      reinterpret_cast<void**>(render.GetAddressOf()));
  if (FAILED(result)) {
    error->SetError(Failure(L"IAudioClient::GetService(IAudioRenderClient)", result));
    return;
  }
  HRESULT failure = S_OK;
  const RenderResult played =
      Render(client.Get(), render.Get(), pcm, format, loop, *stop, &failure);
  if (FAILED(failure)) {
    error->SetError(Failure(L"audio render", failure));
    return;
  }
  const UINT32 ms =
      static_cast<UINT32>(played.frames * 1000 / format.nSamplesPerSec);
  // Имя устройства — любой длины: строка собирается, а не пишется в буфер.
  const std::wstring report =
      std::to_wstring(format.nSamplesPerSec) + L" Hz, " +
      std::to_wstring(format.nChannels) + L" ch, wrote " + std::to_wstring(ms) +
      L" ms to \"" + FriendlyName(endpoint.Get()) + L"\": " +
      (played.stopped ? L"stopped" : L"end of file");
  error->SetPlay(report);
}

}  // namespace

std::vector<Device> Outputs() {
  std::vector<Device> outputs;
  ComPtr<IMMDeviceEnumerator> enumerator = Enumerator();
  if (enumerator == nullptr) {
    return outputs;
  }
  // Активные устройства вывода — та же выборка, по которой WebRTC индексирует
  // динамики (SetPlayoutDevice).
  ComPtr<IMMDeviceCollection> collection;
  if (FAILED(enumerator->EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE,
                                           &collection)) ||
      collection == nullptr) {
    return outputs;
  }
  UINT count = 0;
  if (FAILED(collection->GetCount(&count))) {
    return outputs;
  }
  for (UINT index = 0; index < count; index++) {
    ComPtr<IMMDevice> device;
    LPWSTR id = nullptr;
    if (FAILED(collection->Item(index, &device)) || device == nullptr ||
        FAILED(device->GetId(&id)) || id == nullptr) {
      continue;
    }
    Device entry;
    entry.id = id;
    CoTaskMemFree(id);
    entry.name = FriendlyName(device.Get());
    outputs.push_back(std::move(entry));
  }
  return outputs;
}

State Snapshot() {
  State state;
  ComPtr<IMMDeviceEnumerator> enumerator = Enumerator();
  if (enumerator == nullptr) {
    return state;
  }
  ComPtr<IMMDevice> communication =
      DeviceById(enumerator.Get(), std::wstring());
  ComPtr<IMMDevice> console_device;
  enumerator->GetDefaultAudioEndpoint(eRender, eConsole, &console_device);
  if (communication != nullptr) {
    state.output = FriendlyName(communication.Get());
  }
  if (console_device != nullptr) {
    state.console_output = FriendlyName(console_device.Get());
  }
  for (const Device& device : Outputs()) {
    state.outputs.push_back(device.name);
  }
  if (communication == nullptr) {
    return state;
  }
  // Громкость и mute устройства для связи.
  ComPtr<IAudioEndpointVolume> endpoint_volume;
  if (SUCCEEDED(communication->Activate(
          __uuidof(IAudioEndpointVolume), CLSCTX_ALL, nullptr,
          reinterpret_cast<void**>(endpoint_volume.GetAddressOf())))) {
    float volume = 0;
    BOOL muted = FALSE;
    if (SUCCEEDED(endpoint_volume->GetMasterVolumeLevelScalar(&volume))) {
      state.has_volume = true;
      state.volume = volume;
    }
    if (SUCCEEDED(endpoint_volume->GetMute(&muted))) {
      state.has_muted = true;
      state.muted = muted != FALSE;
    }
  }
  // Приложение в микшере: громкость и mute нашей сессии на этом устройстве
  // (до первого потока сессии ещё нет — тогда останется неизвестным).
  ComPtr<IAudioSessionManager> manager;
  if (SUCCEEDED(communication->Activate(
          __uuidof(IAudioSessionManager), CLSCTX_ALL, nullptr,
          reinterpret_cast<void**>(manager.GetAddressOf())))) {
    ComPtr<ISimpleAudioVolume> session;
    if (SUCCEEDED(manager->GetSimpleAudioVolume(nullptr, 0, &session))) {
      float volume = 0;
      BOOL muted = FALSE;
      if (SUCCEEDED(session->GetMasterVolume(&volume))) {
        state.has_app_volume = true;
        state.app_volume = volume;
      }
      if (SUCCEEDED(session->GetMute(&muted))) {
        state.has_app_muted = true;
        state.app_muted = muted != FALSE;
      }
    }
  }
  return state;
}

Player::Player() : error_(std::make_shared<ErrorSlot>()) {}

Player::~Player() {
  Stop();
}

void Player::Play(const std::wstring& path, const std::wstring& device,
                  bool loop) {
  std::lock_guard<std::mutex> lock(mutex_);
  HaltLocked();
  error_->Clear();
  stop_ = std::make_shared<std::atomic<bool>>(false);
  thread_ = std::thread([stop = stop_, error = error_, path, device, loop]() {
    PlayThread(stop, error, path, device, loop);
  });
}

void Player::Stop() {
  std::lock_guard<std::mutex> lock(mutex_);
  HaltLocked();
}

std::wstring Player::last_error() const {
  return error_->GetError();
}

std::wstring Player::last_play() const {
  return error_->GetPlay();
}

void Player::HaltLocked() {
  if (stop_ != nullptr) {
    stop_->store(true);
  }
  if (thread_.joinable()) {
    thread_.join();
  }
  stop_.reset();
}

}  // namespace audio_output
