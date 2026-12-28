import Flutter
import Photos
import QuickLook
import UIKit
import UniformTypeIdentifiers

/// Файлы и медиа чата для системы (см. lib/chats/media_files.dart). Канал
/// `net.iperon.messenger/files`:
/// - `open` {path} → Quick Look (просмотр с кнопкой «Поделиться»); `false` —
///   такой тип Quick Look не показывает;
/// - `copy` {paths} → в буфер обмена: каждый файл — отдельный элемент с типом
///   по расширению (`public.jpeg`, `public.mpeg-4` …), так фото и видео
///   вставляются в другие приложения;
/// - `saveToGallery` {path, video} → в «Фото» (доступ только на добавление);
///   ошибка `denied` — доступа нет;
/// - `saveFile` {path} → «Сохранить в Файлы» (экспорт копии); `false` —
///   отменили;
/// - `clipboardHasMedia` → есть ли в буфере обмена вложения — фото, видео или
///   файл (по типам, без чтения содержимого — iOS не спрашивает «Разрешить
///   вставку»);
/// - `pasteMedia` {dir} → вложения из буфера обмена файлами в `dir`: каждый
///   элемент — один файл, порядок сохраняется, тип по приоритету видео →
///   картинка → файл (картинки не JPEG / PNG / GIF — перекодируются в JPEG;
///   файл — любой тип, кроме текстовых представлений (строки, HTML, RTF,
///   attributed string «Заметок») и адресов, их вставляет движок текстом;
///   webarchive со строкой в элементе (подсказка «Вставить из Заметки») —
///   тоже текст, без строки — файл) →
///   [{path, video, file, name}] (`name` — имя из буфера, например у копии из
///   «Файлов»; пусто — файл остался `paste_…`);
/// - `setKeyboardPaste` {dir} → включить/выключить перехват вставки в поле
///   ввода (KeyboardPaste): вложения приходят событием `keyboardPaste`.
/// Буфер сменился, пока приложение на экране, — вызов `clipboardChanged` в Dart.
final class MediaFiles: NSObject {
  static let shared = MediaFiles()

  private var channel: FlutterMethodChannel?
  private var previewURL: URL?
  private var exportResult: FlutterResult?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "net.iperon.messenger/files", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    self.channel = channel
    // Подсказка клавиатуры iOS 27 и ⌘V с фото или файлом: перехват paste в
    // поле ввода движка (см. KeyboardPaste).
    KeyboardPaste.shared.install(channel: channel)
    // Буфер сменился, пока мы на экране (скопировали здесь же) — сказать Dart.
    NotificationCenter.default.addObserver(
      forName: UIPasteboard.changedNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.channel?.invokeMethod("clipboardChanged", arguments: nil)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "open":
      guard let path = args["path"] as? String else {
        return result(FlutterError(code: "args", message: "path", details: nil))
      }
      open(URL(fileURLWithPath: path), result: result)
    case "copy":
      guard let paths = args["paths"] as? [String], !paths.isEmpty else {
        return result(FlutterError(code: "args", message: "paths", details: nil))
      }
      copy(paths.map { URL(fileURLWithPath: $0) }, result: result)
    case "saveToGallery":
      guard let path = args["path"] as? String else {
        return result(FlutterError(code: "args", message: "path", details: nil))
      }
      saveToGallery(URL(fileURLWithPath: path), video: args["video"] as? Bool ?? false, result: result)
    case "clipboardHasMedia":
      result(Self.clipboardHasMedia())
    case "pasteMedia":
      guard let dir = args["dir"] as? String else {
        return result(FlutterError(code: "args", message: "dir", details: nil))
      }
      pasteMedia(into: URL(fileURLWithPath: dir), result: result)
    case "setKeyboardPaste":
      KeyboardPaste.shared.setActive(args["dir"] as? String)
      result(nil)
    case "saveFile":
      guard let path = args["path"] as? String else {
        return result(FlutterError(code: "args", message: "path", details: nil))
      }
      export(URL(fileURLWithPath: path), result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Открыть

  private func open(_ url: URL, result: @escaping FlutterResult) {
    guard QLPreviewController.canPreview(url as NSURL), let top = Self.topViewController() else {
      return result(false)
    }
    previewURL = url
    let preview = QLPreviewController()
    preview.dataSource = self
    top.present(preview, animated: true)
    result(true)
  }

  // MARK: - Буфер обмена

  private func copy(_ urls: [URL], result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      var items: [[String: Any]] = []
      for url in urls {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { continue }
        let type = UTType(filenameExtension: url.pathExtension) ?? .data
        items.append([type.identifier: data])
      }
      DispatchQueue.main.async {
        guard !items.isEmpty else {
          return result(FlutterError(code: "failed", message: "no readable files", details: nil))
        }
        UIPasteboard.general.setItems(items, options: [:])
        result(nil)
      }
    }
  }

  /// Вложения в буфере (медиа или файл) — по типам элементов. Читается и
  /// перехватом вставки (KeyboardPaste).
  static func clipboardHasMedia() -> Bool {
    let pasteboard = UIPasteboard.general
    if pasteboard.hasImages { return true }
    // hasImages знает не все форматы (HEIC из «Фото») — смотрим типы каждого
    // элемента одним вызовом по всему буферу (метаданные без чтения
    // содержимого — iOS не спрашивает «Разрешить вставку»). Правило элемента
    // — общее с extract.
    guard let itemTypes = pasteboard.types(forItemSet: nil) else { return false }
    return itemTypes.contains { types in
      let parsed = types.compactMap { UTType($0) }
      return isItemAttachment(parsed, hasString: parsed.contains { $0.conforms(to: .plainText) })
    }
  }

  /// Вложение ли элемент буфера с типами [types] при строке [hasString] в
  /// нём — общее правило для перехвата (`clipboardHasMedia`) и раскладки
  /// (`extract`). Картинка и видео — всегда; не-файловое представление —
  /// нет (см. `isFileType`).
  static func isItemAttachment(_ types: [UTType], hasString: Bool) -> Bool {
    types.contains { type in
      type.conforms(to: .image) || type.conforms(to: .movie) || isFileType(type, hasString: hasString)
    }
  }

  private func pasteMedia(into dir: URL, result: @escaping FlutterResult) {
    let items = UIPasteboard.general.items
    DispatchQueue.global(qos: .userInitiated).async {
      let pasted = Self.extract(items, into: dir, stamp: Int(Date().timeIntervalSince1970 * 1000))
      DispatchQueue.main.async { result(pasted) }
    }
  }

  /// Вложения из элементов буфера [items] файлами в [dir] — прочтением
  /// пользуется и перехват вставки (KeyboardPaste). См. комментарий канала.
  static func extract(_ items: [[String: Any]], into dir: URL, stamp: Int) -> [[String: Any]] {
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    var pasted: [[String: Any]] = []
    for (i, item) in items.enumerated() {
      // Тип — первый подходящий по приоритету: видео → картинка → файл.
      let types = item.keys.compactMap { key in UTType(key).map { (key, $0) } }
      let hasString = types.contains { $0.1.conforms(to: .plainText) }
      // Элемент без вложения (текст заметки подсказки и т.п.) — пропустить.
      guard isItemAttachment(types.map { $0.1 }, hasString: hasString) else { continue }
      if let (key, type) = types.first(where: { $0.1.conforms(to: .movie) }),
         let data = data(item[key]),
         let entry = write(data, ext: type.preferredFilenameExtension ?? "mp4", video: true, file: false, name: "", dir: dir, stamp: stamp, i: i) {
        pasted.append(entry)
        continue
      }
      if let (key, type) = types.first(where: { $0.1.conforms(to: .image) }) {
        var data = data(item[key])
        var ext = type.preferredFilenameExtension ?? "jpg"
        // HEIC, TIFF и прочее — в JPEG: так фото уйдёт как обычное.
        if ![UTType.jpeg, .png, .gif].contains(type) {
          let image = item[key] as? UIImage ?? data.flatMap { UIImage(data: $0) }
          data = image?.jpegData(compressionQuality: 0.95)
          ext = "jpg"
        }
        if let data, let entry = write(data, ext: ext, video: false, file: false, name: "", dir: dir, stamp: stamp, i: i) {
          pasted.append(entry)
        }
        continue
      }
      // Копия файла из «Файлов»: данные по ссылке, имя — настоящее.
      if let (key, _) = types.first(where: { $0.1.conforms(to: .fileURL) }), let url = item[key] as? URL,
         let data = try? Data(contentsOf: url, options: .mappedIfSafe) {
        let ext = url.pathExtension
        if let entry = write(data, ext: ext.isEmpty ? "bin" : ext, video: false, file: true, name: url.lastPathComponent, dir: dir, stamp: stamp, i: i) {
          pasted.append(entry)
        }
        continue
      }
      // Прочий тип — файлом как есть.
      if let (key, type) = types.first(where: { isFileType($0.1, hasString: hasString) }),
         let data = data(item[key]),
         let entry = write(data, ext: type.preferredFilenameExtension ?? "bin", video: false, file: true, name: "", dir: dir, stamp: stamp, i: i) {
        pasted.append(entry)
      }
    }
    return pasted
  }

  /// Источники текста заметки из буфера подсказки «Вставить из Заметки» —
  /// по приоритету RTF → HTML → HTML из webarchive (порядок ключей словаря
  /// не гарантирован, поэтому проходы раздельные). Заметка — элемент с
  /// webarchive без строки, без картинок и видео, но с текстовым соседом
  /// (RTF, HTML, атрибуты Заметок): текст в нём есть, а движку вставлять
  /// нечего (план 36). Если в буфере есть самостоятельный элемент (фото,
  /// файл, plain-текст) — `[]`: их вставка идёт файлами, подмена буфера
  /// текстом потеряла бы вложения. Данные больше 1 МБ не берём — парсинг
  /// HTML на главном потоке; заметка больше мегабайта уходит файлом.
  /// Парсинг данных — на главном потоке (`noteText`), здесь только
  /// детекция по метаданным.
  static func noteTextSources(from items: [[String: Any]]) -> [(data: Data, rtf: Bool)] {
    var sources: [(data: Data, rtf: Bool)] = []
    for item in items {
      let pairs = item.keys.compactMap { key in UTType(key).map { (key, $0) } }
      let types = pairs.map { $0.1 }
      let isNote = types.contains(where: { $0.identifier == "com.apple.webarchive" })
        && !types.contains(where: { $0.conforms(to: .plainText) })
        && !types.contains(where: { $0.conforms(to: .image) || $0.conforms(to: .movie) })
        && types.contains(where: { $0.conforms(to: .rtf) || $0.conforms(to: .html)
          || $0.identifier == "com.apple.uikit.attributedstring"
          || $0.identifier.hasPrefix("com.apple.notes.") })
      guard isNote else { return [] }
      if let (key, _) = pairs.first(where: { $0.1.conforms(to: .rtf) }),
         let data = item[key] as? Data, data.count <= 1_000_000 {
        sources.append((data, true))
      }
      if let (key, _) = pairs.first(where: { $0.1.conforms(to: .html) }),
         let data = item[key] as? Data, data.count <= 1_000_000 {
        sources.append((data, false))
      }
      if let (key, _) = pairs.first(where: { $0.1.identifier == "com.apple.webarchive" }),
         let data = item[key] as? Data, data.count <= 1_000_000,
         let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
         let archive = plist as? [String: Any],
         let main = archive["WebMainResource"] as? [String: Any],
         let html = main["WebResourceData"] as? Data, html.count <= 1_000_000 {
        sources.append((html, false))
      }
    }
    return sources
  }

  /// Текст из данных RTF или HTML. HTML-импорт `NSAttributedString` —
  /// только на главном потоке: на фоновом импортер пытается
  /// синхронизироваться с main, не может и время́тся (документация Apple).
  /// Пустоту проверяем по триму, возвращаем исходную строку — трим съел бы
  /// значимые отступы (скопированный код).
  static func noteText(data: Data, rtf: Bool) -> String? {
    let attributed = try? NSAttributedString(
      data: data,
      options: [.documentType: rtf ? NSAttributedString.DocumentType.rtf : .html],
      documentAttributes: nil,
    )
    guard let string = attributed?.string,
          !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      return nil
    }
    return string
  }

  /// Записать данные в `paste_<штамп>_<номер>.<расширение>`; настоящее имя
  /// ([name]) наводит Dart — уникальное в каталоге. `nil` — не записалось.
  private static func write(_ data: Data, ext: String, video: Bool, file: Bool, name: String, dir: URL, stamp: Int, i: Int) -> [String: Any]? {
    let url = dir.appendingPathComponent("paste_\(stamp)_\(i).\(ext)")
    guard (try? data.write(to: url)) != nil else { return nil }
    return ["path": url.path, "video": video, "file": file, "name": name]
  }

  /// Файловое ли представление [type] в элементе со строкой [hasString]:
  /// текст, служебные типы Заметок и webarchive со строкой (подсказка
  /// «Вставить из Заметки» кладёт заметку: webarchive и строка рядом) — не
  /// файл, не-файловый адрес — не файл, прочее — файл (план 36). Общее
  /// правило перехвата (`isItemAttachment`) и раскладки (`extract`).
  private static func isFileType(_ type: UTType, hasString: Bool) -> Bool {
    if isTextType(type) { return false }
    if type.identifier == "com.apple.webarchive" && hasString { return false }
    return !(type.conforms(to: .url) && !type.conforms(to: .fileURL))
  }

  /// Текстовые представления буфера: строки (в т. ч. HTML и RTF), attributed
  /// string UIKit и закрытые типы Заметок `com.apple.notes.*` (в том числе
  /// `com.apple.notes.richtext` — основной формат копии Заметок). Все они
  /// едут рядом с текстом, конформят к `public.data`, а не к `.text`, и без
  /// исключения текст из Заметок считается вложением и перехватывается
  /// файлом (план 36). Отдельных UTType для них в SDK нет — сравниваем
  /// идентификаторы; файлом Заметки не копируются никогда, так что префикс
  /// безопасен. webarchive здесь не текст — он текст только рядом со
  /// строкой (подсказка «Вставить из Заметки»), см. `isFileType`;
  /// сам по себе это настоящий файл.
  private static func isTextType(_ type: UTType) -> Bool {
    if type.conforms(to: .text) { return true }
    let id = type.identifier
    return id == "com.apple.uikit.attributedstring" || id.hasPrefix("com.apple.notes.")
  }

  /// Содержимое элемента буфера: данные, картинка или ссылка на файл.
  private static func data(_ value: Any?) -> Data? {
    switch value {
    case let data as Data: return data
    case let image as UIImage: return image.pngData()
    case let url as URL: return try? Data(contentsOf: url, options: .mappedIfSafe)
    default: return nil
    }
  }

  // MARK: - Галерея

  private func saveToGallery(_ url: URL, video: Bool, result: @escaping FlutterResult) {
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        return DispatchQueue.main.async { result(FlutterError(code: "denied", message: nil, details: nil)) }
      }
      PHPhotoLibrary.shared().performChanges({
        let request = PHAssetCreationRequest.forAsset()
        request.addResource(with: video ? .video : .photo, fileURL: url, options: nil)
      }) { ok, error in
        DispatchQueue.main.async {
          ok ? result(nil) : result(FlutterError(code: "failed", message: error?.localizedDescription, details: nil))
        }
      }
    }
  }

  // MARK: - Сохранить в Файлы

  private func export(_ url: URL, result: @escaping FlutterResult) {
    guard let top = Self.topViewController() else { return result(false) }
    exportResult?(false)
    exportResult = result
    let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
    picker.delegate = self
    top.present(picker, animated: true)
  }

  private func finishExport(_ saved: Bool) {
    exportResult?(saved)
    exportResult = nil
  }

  /// Верхний показанный контроллер окна приложения — от него показываем
  /// системные экраны поверх Flutter.
  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap { $0.windows }
    var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}

extension MediaFiles: QLPreviewControllerDataSource {
  func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
    previewURL == nil ? 0 : 1
  }

  func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
    (previewURL ?? URL(fileURLWithPath: "")) as NSURL
  }
}

extension MediaFiles: UIDocumentPickerDelegate {
  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finishExport(true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finishExport(false)
  }
}
