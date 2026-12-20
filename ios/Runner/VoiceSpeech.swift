import AVFoundation
import Flutter
import Foundation
import Speech

/// Голосовое сразу с текстом (план 29): один микрофон на файл голосового и
/// распознаватель. Плагин записи (`record`, `startStream`) отдаёт звук порциями
/// PCM16 в Dart, а Dart возвращает их сюда: `feed` пишет порцию в файл
/// голосового и отдаёт её распознавателю Apple (on-device). Плагин
/// `speech_to_text` так не умеет — он слушает микрофон сам, а второй захват
/// iOS не даёт (план 28, шаг 7).
///
/// Канал `net.iperon.messenger/voice_speech`:
/// - `openFile` {path, captureId, sampleRate, bitRate} → завести файл
///   голосового (AAC в `.m4a`); ошибка `file`;
/// - `closeFile` {captureId} → дописать и закрыть файл своего захвата и
///   вернуть `path`; `null` — файла этого захвата в мосте уже нет (чужой не
///   трогается: владелец мог бросить этот захват и завести новый); ошибка
///   `file_write_failed` —
///   в файл не дописалось (не хватило места, сбой кодировщика): голосовое
///   считается не записавшимся;
/// - `start` {localeId} → начать распознавание; ошибки `no_recognizer` и
///   `on_device_not_supported` (сообщения как у плагина — по ним движок
///   прячет распознавание на устройстве);
/// - `feed` {pcm} → порция PCM16 моно;
/// - `end` → конца звука больше нет: распознаватель доводит сказанное до
///   финального результата;
/// - `cancel` {restarting} → закончить распознавание без финального результата;
///   `restarting` — сейчас начнётся новый запрос (конец фразы), звук копится
///   для него;
/// - `supported` → умеет ли натив кормить распознаватель чужим звуком. Метод
///   для Android (там он проверяет `EXTRA_AUDIO_SOURCE`): на iOS буферами
///   кормит всегда — `true`.
/// События (канал `net.iperon.messenger/voice_speech/events`) — те же, что у
/// плагина: `status` {value: `listening` | `done`}, `error` {message,
/// permanent}, `result` {alternates: [{words, confidence}], final}.
final class VoiceSpeech: NSObject, FlutterStreamHandler, SFSpeechRecognitionTaskDelegate {
  static let shared = VoiceSpeech()

  private var eventSink: FlutterEventSink?

  /// Файл и запрос трогают только здесь: порции приходят по одной, а делегат
  /// распознавателя — со своей очереди.
  private let queue = DispatchQueue(label: "net.iperon.messenger.voice_speech", qos: .userInitiated)

  private var file: AVAudioFile?
  private var filePath: String?

  /// Номер захвата владельца, которому открыт файл: `closeFile` чужого не
  /// трогает — владелец мог бросить этот захват, пока натив отвечал, и завести
  /// новый.
  private var fileCaptureId = 0
  private var sampleRate = 44100.0

  private var recognizer: SFSpeechRecognizer?
  private var request: SFSpeechAudioBufferRecognitionRequest?
  private var task: SFSpeechRecognitionTask?

  /// Звук между запросами (перезапуск после конца фразы): уйдёт в новый
  /// запрос — первый слог после паузы не теряется. Стирается только с новым
  /// файлом: отмена перед перезапуском не должна терять накопленное.
  private var pending = Data()
  private static let pendingLimit = 44100 * 2 * 3 / 2  // 1,5 с PCM16 44,1 кГц

  /// Копим ли звук между запросами: да, пока слушание продолжается (после конца
  /// фразы движок начнёт новый запрос); после окончательной отмены — нет.
  private var accepting = true

  /// Конец звука объявлен (`end`): порции в запрос больше не идут.
  private var ended = false

  /// Ошибка записи в файл (не хватило места, сбой кодировщика): её вернёт
  /// `closeFile` — испорченное голосовое не отправляют.
  private var writeError: Error?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "net.iperon.messenger/voice_speech", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    FlutterEventChannel(name: "net.iperon.messenger/voice_speech/events", binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  // MARK: - Канал

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "openFile":
      guard let path = args["path"] as? String else {
        return result(FlutterError(code: "args", message: "path", details: nil))
      }
      openFile(
        path, captureId: args["captureId"] as? Int ?? 0, sampleRate: args["sampleRate"] as? Int ?? 44100,
        bitRate: args["bitRate"] as? Int ?? 32000, result: result)
    case "closeFile":
      guard let captureId = args["captureId"] as? Int else {
        return result(FlutterError(code: "args", message: "captureId", details: nil))
      }
      queue.async { [weak self] in
        guard let self else { return DispatchQueue.main.async { result(nil) } }
        // Файл чужого захвата: не наш — закрыть нельзя.
        guard self.fileCaptureId == captureId else { return DispatchQueue.main.async { result(nil) } }
        let path = self.filePath
        let failure = self.writeError
        self.file = nil
        self.filePath = nil
        self.writeError = nil
        DispatchQueue.main.async {
          if let failure {
            result(FlutterError(code: "file_write_failed", message: failure.localizedDescription, details: nil))
          } else {
            result(path)
          }
        }
      }
    case "start":
      guard let localeId = args["localeId"] as? String else {
        return result(FlutterError(code: "args", message: "localeId", details: nil))
      }
      start(localeId: localeId, result: result)
    case "feed":
      guard let pcm = args["pcm"] as? FlutterStandardTypedData else {
        return result(FlutterError(code: "args", message: "pcm", details: nil))
      }
      queue.async { [weak self] in self?.write(pcm.data) }
      result(nil)
    case "end":
      queue.async { [weak self] in
        guard let self else { return }
        self.ended = true
        self.request?.endAudio()
      }
      result(nil)
    case "supported":
      result(true)
    case "cancel":
      let restarting = args["restarting"] as? Bool ?? false
      queue.async { [weak self] in
        guard let self else { return }
        self.finishRecognition()
        if !restarting {
          self.accepting = false
          self.pending.removeAll(keepingCapacity: true)
        }
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Файл

  private func openFile(
    _ path: String, captureId: Int, sampleRate: Int, bitRate: Int, result: @escaping FlutterResult
  ) {
    queue.async { [weak self] in
      guard let self else { return DispatchQueue.main.async { result(false) } }
      // Прошлый не закрыт (запись оборвалась) — закрываем здесь; звук,
      // накопленный с той записи, в новое распознавание не попадает.
      self.file = nil
      self.filePath = nil
      self.fileCaptureId = captureId
      self.writeError = nil
      self.pending.removeAll(keepingCapacity: true)
      // Распознаватель начнёт слушать вот-вот: сказанное до его старта — первому запросу.
      self.accepting = true
      self.ended = false
      self.sampleRate = Double(sampleRate)
      do {
        self.file = try AVAudioFile(
          forWriting: URL(fileURLWithPath: path),
          settings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: bitRate,
          ],
          // AAC-кодер принимает только float32.
          commonFormat: .pcmFormatFloat32, interleaved: false)
        self.filePath = path
        DispatchQueue.main.async { result(true) }
      } catch {
        NSLog("IPERON_VOICE speech file not opened: \(error)")
        DispatchQueue.main.async {
          result(FlutterError(code: "file", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  // MARK: - Распознаватель

  private func start(localeId: String, result: @escaping FlutterResult) {
    guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId)) else {
      return result(
        FlutterError(code: "no_recognizer", message: "Failed to create speech recognizer", details: nil))
    }
    if !recognizer.supportsOnDeviceRecognition {
      return result(
        FlutterError(
          code: "on_device_not_supported",
          message: "on device recognition is not supported on this device", details: nil))
    }
    queue.async { [weak self] in
      guard let self else { return }
      // Чужой запрос (перезапуск без отмены) гасим, накопленный звук — новому.
      self.finishRecognition()
      self.recognizer = recognizer
      self.beginRequest()
    }
    result(true)
  }

  private func beginRequest() {
    guard let recognizer else { return }
    let request = SFSpeechAudioBufferRecognitionRequest()
    request.shouldReportPartialResults = true
    request.requiresOnDeviceRecognition = true
    request.taskHint = .dictation
    if #available(iOS 16.0, *) { request.addsPunctuation = true }
    self.request = request
    self.ended = false
    self.accepting = true
    task = recognizer.recognitionTask(with: request, delegate: self)
    if let buffered = buffer(from: pending) {
      request.append(buffered)
      pending.removeAll(keepingCapacity: true)
    }
    emit(["event": "status", "value": "listening"])
  }

  private func write(_ pcm: Data) {
    // Запроса нет — конец фразы, движок вот-вот начнёт новый: копим для него.
    if request == nil, accepting {
      pending.append(pcm)
      // Лимит с запасом до половины: накопленное перекладывается редко, не каждой порцией.
      if pending.count > Self.pendingLimit { pending = Data(pending.suffix(Self.pendingLimit / 2)) }
    }
    guard file != nil || request != nil else { return }
    guard let buffer = buffer(from: pcm) else { return }
    if let file {
      do {
        try file.write(from: buffer)
      } catch {
        NSLog("IPERON_VOICE speech file write failed: \(error)")
        if writeError == nil { writeError = error }
      }
    }
    if !ended { request?.append(buffer) }
  }

  /// PCM16 → float32 в формате файла (AAC-кодер принимает только его);
  /// файла нет — в формате потока той же частоты.
  private func buffer(from pcm: Data) -> AVAudioPCMBuffer? {
    let frames = pcm.count / 2
    guard frames > 0 else { return nil }
    guard
      let format = file?.processingFormat
        ?? AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)),
      let samples = buffer.floatChannelData?[0]
    else { return nil }
    buffer.frameLength = AVAudioFrameCount(frames)
    pcm.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
      for i in 0..<frames {
        samples[i] = Float(raw.loadUnaligned(fromByteOffset: i * 2, as: Int16.self)) / 32768
      }
    }
    return buffer
  }

  /// Конец распознавания: отменённого или законченного самого. Поздние
  /// колбэки погашенной задачи не наши — игнорируются.
  private func finishRecognition() {
    task?.cancel()
    task = nil
    request = nil
  }

  private func emit(_ event: [String: Any]) {
    DispatchQueue.main.async { [weak self] in self?.eventSink?(event) }
  }

  private func emitResult(_ transcriptions: [SFTranscription], isFinal: Bool) {
    emit([
      "event": "result",
      "final": isFinal,
      "alternates": transcriptions.map {
        [
          "words": $0.formattedString,
          // Уверенности у фразы нет — средняя по её сегментам, как у плагина.
          "confidence": $0.segments.isEmpty ? 0 : Double($0.segments.map(\.confidence).reduce(0, +)) / Double($0.segments.count),
        ]
      },
    ])
  }

  /// Словарь ошибок — как у плагина, чтобы движок различал их теми же кодами.
  /// Тишина (1020) и «перезапустите» (203) — конец фразы, а не сбой: слушание
  /// продолжится новым запросом.
  private static func message(for error: NSError) -> String {
    switch error.code {
    case 102: return "error_assets_not_installed"
    case 201: return "error_speech_recognizer_disabled"
    case 203, 1020: return "error_speech_timeout"
    case 1110: return "error_no_match"
    case 301: return "error_request_cancelled"
    case 1100: return "error_speech_recognizer_already_active"
    case 1101: return "error_speech_recognizer_connection_invalidated"
    case 1107: return "error_speech_recognizer_connection_interrupted"
    case 1700: return "error_speech_recognizer_request_not_authorized"
    default: return "error_unknown (\(error.code))"
    }
  }

  // MARK: - FlutterStreamHandler

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  // MARK: - SFSpeechRecognitionTaskDelegate

  func speechRecognitionTask(
    _ task: SFSpeechRecognitionTask, didHypothesizeTranscription transcription: SFTranscription
  ) {
    queue.async { [weak self] in
      guard let self, task === self.task else { return }
      self.emitResult([transcription], isFinal: false)
    }
  }

  func speechRecognitionTask(
    _ task: SFSpeechRecognitionTask, didFinishRecognition recognitionResult: SFSpeechRecognitionResult
  ) {
    queue.async { [weak self] in
      guard let self, task === self.task else { return }
      self.emitResult(recognitionResult.transcriptions, isFinal: recognitionResult.isFinal)
    }
  }

  func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didFinishSuccessfully successfully: Bool) {
    queue.async { [weak self] in
      guard let self, task === self.task else { return }
      self.task = nil
      self.request = nil
      if !successfully, let error = task.error as NSError? {
        self.emit(["event": "error", "message": Self.message(for: error), "permanent": true])
      }
      self.emit(["event": "status", "value": "done"])
    }
  }
}
