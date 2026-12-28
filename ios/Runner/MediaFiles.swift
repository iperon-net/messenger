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
    return itemTypes.contains { isItemAttachment($0.compactMap { UTType($0) }) }
  }

  /// Вложение ли элемент буфера с типами [types] — общее правило перехвата
  /// (`clipboardHasMedia`) и раскладки (`extract`), только по метаданным.
  /// По приоритету:
  /// 1. картинка или видео — вложение всегда;
  /// 2. копия файла (`public.file-url`, из «Файлов») — вложение;
  /// 3. в элементе есть строка (`public.plain-text`) — её вставит движок,
  ///    что бы ни ехало рядом: «Заметки» и другие системные приложения кладут
  ///    в один элемент строку и закрытые rich-типы (`com.apple.flat-rtfd`,
  ///    `com.apple.webarchive`), перечислить их все невозможно — 0.0.732–
  ///    0.0.736 закрывали по одному на сборку (план 36). Исключение — явный
  ///    файл с расширением (PDF, ZIP…): строка рядом его не отменяет
  ///    (тот же фильтр, что в раскладке, — `isFileType(_:hasString:)`);
  /// 4. строки нет: известные текстовые представления (HTML, RTF, типы
  ///    Заметок) и адрес — не вложение, остальное — файл.
  static func isItemAttachment(_ types: [UTType]) -> Bool {
    if types.contains(where: { $0.conforms(to: .image) || $0.conforms(to: .movie) }) { return true }
    if types.contains(where: { $0.conforms(to: .fileURL) }) { return true }
    let hasString = types.contains { $0.conforms(to: .plainText) }
    return types.contains { isFileType($0, hasString: hasString) }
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
      // Элемент без вложения (текст с rich-типами и т.п.) — пропустить.
      guard isItemAttachment(types.map { $0.1 }) else { continue }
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
      // Прочий тип — файлом как есть — тот же фильтр, что в обнаружении.
      // Из нескольких файловых представлений первым идёт тип с расширением
      // (порядок ключей словаря не гарантирован, без этого выбор менялся от
      // вставки к вставке); до первого, что удалось прочесть и записать.
      let fileTypes = types.filter { isFileType($0.1, hasString: hasString) }.sorted { a, b in
        let aExt = !(a.1.preferredFilenameExtension ?? "").isEmpty
        let bExt = !(b.1.preferredFilenameExtension ?? "").isEmpty
        return aExt != bExt ? aExt : a.1.identifier < b.1.identifier
      }
      for (key, type) in fileTypes {
        guard let data = data(item[key]),
              let entry = write(data, ext: type.preferredFilenameExtension ?? "bin", video: false, file: true, name: "", dir: dir, stamp: stamp, i: i)
        else { continue }
        pasted.append(entry)
        break
      }
    }
    return pasted
  }

  /// Формат данных — кандидат текста заметки (см. `noteTextSources`).
  enum NoteTextFormat { case rtf, rtfd, html }

  /// Кандидат текста заметки — данные и формат.
  struct NoteTextSource {
    let data: Data
    let format: NoteTextFormat
  }

  /// Потолок разбора заметки: он идёт на главном потоке, заметка больше
  /// уходит файлом.
  private static let noteTextLimit = (bytes: 2_000_000, attempts: 12)

  /// Кандидаты текста заметки — по одному массиву на элемент буфера, внутри
  /// элемента по приоритету RTF → HTML → RTFD → HTML из webarchive (порядок
  /// ключей словаря не гарантирован, поэтому проходы раздельные). Заметка —
  /// элемент с rich-контейнером (`isRichContainer`) рядом ещё с одним
  /// rich/текстовым представлением, без строки: текст в нём есть, а движку
  /// вставлять нечего (план 36; со строкой элемент вообще не вложение —
  /// `isItemAttachment`). Одинокий контейнер — не заметка: настоящий
  /// `.webarchive`-файл из нашего `copy`. `nil` — текст не извлекаем,
  /// вставка файлами: заметки нет либо рядом самостоятельное вложение (фото,
  /// видео, копия файла, явный файл с расширением — подмена буфера текстом
  /// потеряла бы их), нет данных для разбора или превышен `noteTextLimit`.
  /// Здесь только детекция по метаданным, парсинг — на главном потоке
  /// (`noteText`).
  static func noteTextSources(from items: [[String: Any]]) -> [[NoteTextSource]]? {
    var groups: [[NoteTextSource]] = []
    var bytes = 0
    var attempts = 0
    for item in items {
      let pairs = item.keys.compactMap { key in UTType(key).map { (key, $0) } }
      let types = pairs.map { $0.1 }
      let rich = types.filter {
        isRichContainer($0) || $0.conforms(to: .rtf) || $0.conforms(to: .html)
          || $0.identifier == "com.apple.uikit.attributedstring"
          || $0.identifier.hasPrefix("com.apple.notes.")
      }
      let isNote = types.contains(where: isRichContainer) && rich.count > 1
        && !types.contains(where: { $0.conforms(to: .plainText) })
        && !types.contains { $0.conforms(to: .image) || $0.conforms(to: .movie) || $0.conforms(to: .fileURL) }
        // Самостоятельный файл — явный тип с расширением (тот же фильтр,
        // что у элемента со строкой); служебный тип без расширения рядом
        // файлом не считается.
        && !types.contains { !isRichContainer($0) && isFileType($0, hasString: true) }
      guard isNote else { return nil }
      var group: [NoteTextSource] = []
      // Суммарный потолок — при добавлении кандидата, а не в конце: большой
      // архив не разбирается вовсе.
      func add(_ data: Data, _ format: NoteTextFormat) -> Bool {
        bytes += data.count
        attempts += 1
        guard bytes <= noteTextLimit.bytes, attempts <= noteTextLimit.attempts else { return false }
        group.append(NoteTextSource(data: data, format: format))
        return true
      }
      var withinLimit = true
      func source(_ matches: (UTType) -> Bool, _ format: NoteTextFormat) {
        guard withinLimit, let (key, _) = pairs.first(where: { matches($0.1) }),
              let data = item[key] as? Data else { return }
        withinLimit = add(data, format)
      }
      source({ $0.conforms(to: .rtf) }, .rtf)
      source({ $0.conforms(to: .html) }, .html)
      // `com.apple.flat-rtfd` — RTFD-данные NSAttributedString: системные
      // приложения пишут их через `data(from:documentAttributes:)` с `.rtfd`,
      // читаются тем же документ-типом.
      source({ $0.identifier == "com.apple.flat-rtfd" }, .rtfd)
      if withinLimit, let (key, _) = pairs.first(where: { $0.1.identifier == "com.apple.webarchive" }),
         let html = (item[key] as? Data).flatMap(Self.html(fromWebArchive:)) {
        withinLimit = add(html, .html)
      }
      guard withinLimit, !group.isEmpty else { return nil }
      groups.append(group)
    }
    return groups.isEmpty ? nil : groups
  }

  /// HTML из webarchive `data` (свойство `WebResourceData` главного
  /// ресурса); `nil` — не архив или больше потолка разбора заметки.
  private static func html(fromWebArchive data: Data) -> Data? {
    guard data.count <= noteTextLimit.bytes,
          let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
          let archive = plist as? [String: Any],
          let main = archive["WebMainResource"] as? [String: Any] else { return nil }
    return main["WebResourceData"] as? Data
  }

  /// Rich-контейнер — закрытый формат, внутри текст заметки.
  private static func isRichContainer(_ type: UTType) -> Bool {
    type.identifier == "com.apple.webarchive" || type.identifier == "com.apple.flat-rtfd"
  }

  /// Текст из данных RTF, RTFD или HTML. HTML-импорт `NSAttributedString` —
  /// только на главном потоке: на фоновом импортер пытается
  /// синхронизироваться с main, не может и время́тся (документация Apple).
  /// Символы замещения вложений U+FFFC убираем (заметка с картинкой
  /// вставила бы невидимый символ); остальную строку вернём как есть — трим
  /// съел бы значимые отступы (скопированный код). Строка из одних U+FFFC
  /// и пробелов — пусто: заметка из одной картинки текстом не вставляется,
  /// уходит файлом.
  static func noteText(data: Data, format: NoteTextFormat) -> String? {
    let documentType: NSAttributedString.DocumentType
    switch format {
    case .rtf: documentType = .rtf
    case .rtfd: documentType = .rtfd
    case .html: documentType = .html
    }
    let attributed = try? NSAttributedString(
      data: data,
      options: [.documentType: documentType],
      documentAttributes: nil,
    )
    guard let string = attributed?.string else { return nil }
    let text = string.replacingOccurrences(of: "\u{FFFC}", with: "")
    return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
  }

  /// Записать данные в `paste_<штамп>_<номер>.<расширение>`; настоящее имя
  /// ([name]) наводит Dart — уникальное в каталоге. `nil` — не записалось.
  private static func write(_ data: Data, ext: String, video: Bool, file: Bool, name: String, dir: URL, stamp: Int, i: Int) -> [String: Any]? {
    let url = dir.appendingPathComponent("paste_\(stamp)_\(i).\(ext)")
    guard (try? data.write(to: url)) != nil else { return nil }
    return ["path": url.path, "video": video, "file": file, "name": name]
  }

  /// Файловое ли представление [type] в элементе, где строка — [hasString].
  /// Общее правило перехвата (`isItemAttachment`) и раскладки (`extract`).
  /// Текст (в т. ч. HTML и RTF), служебные типы Заметок и не-файловый адрес —
  /// не файл. Рядом со строкой файл — только явный тип с расширением (PDF,
  /// ZIP…): закрытые rich-контейнеры (`com.apple.flat-rtfd`,
  /// `com.apple.webarchive`) — представление той же строки. Без строки
  /// остальное — файл (в т. ч. webarchive: один — настоящий файл, с rich-
  /// соседом — заметка для плана-Б, `noteTextSources`).
  private static func isFileType(_ type: UTType, hasString: Bool) -> Bool {
    if isTextType(type) { return false }
    if type.conforms(to: .url) && !type.conforms(to: .fileURL) { return false }
    if hasString {
      return !(type.preferredFilenameExtension ?? "").isEmpty && type.identifier != "com.apple.webarchive"
    }
    return true
  }

  /// Текстовые представления буфера: строки (в т. ч. HTML и RTF), attributed
  /// string UIKit и закрытые типы Заметок `com.apple.notes.*`. Все они едут
  /// рядом с текстом, конформят к `public.data`, а не к `.text`, и без
  /// исключения текст из Заметок считается вложением и перехватывается
  /// файлом (план 36). Отдельных UTType для них в SDK нет — сравниваем
  /// идентификаторы; файлом Заметки не копируются никогда, так что префикс
  /// безопасен. Rich-контейнеры (webarchive, flat-rtfd) здесь не текст —
  /// рядом со строкой их отменяет `isItemAttachment`, без строки это файл
  /// (или заметка для плана-Б, `noteTextSources`).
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
