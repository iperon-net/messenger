import Flutter
import UIKit

/// Перехват вставки в поле ввода Flutter (FlutterTextInputView): движок умеет
/// вставлять только строки, поэтому подсказка клавиатуры iOS 27 «Вставить из
/// …» и ⌘V с фото или файлом в поле ничего не делают. Пока поле чата активно
/// (Dart включил `setKeyboardPaste` по фокусу) и в буфере есть вложения,
/// `paste:` читает буфер синхронно внутри пользовательского действия вставки
/// (иначе iOS покажет «Разрешить вставку» или отдаст пустой буфер при запрете),
/// раскладывает вложения в файлы и зовёт Dart событием `keyboardPaste` —
/// дальше общий путь «Вставить» из меню (превью с подписью). В остальных
/// случаях работает оригинал движка — вставка текста, поведение не меняется
/// ни в одном поле приложения (см. docs/plans/17-clipboard-paste.md).
///
/// Подменяются реализации двух методов класса движка, найденного по имени
/// (method_setImplementation), оригинальные IMP сохраняются и зовутся в наших
/// методах напрямую. Вызов «оригинала» через селектор не годится: Swift
/// девиртуализует его в прямой вызов нашего же метода (класс final), метод
/// звал бы сам себя до переполнения стека — так и падало на устройстве
/// (crashlog v0.0.702, «Thread stack size exceeded due to excessive
/// recursion»). Ставится один раз в MediaFiles.attach; подменённые методы —
/// self это поле движка, своих ivar не трогаем (только статика).
final class KeyboardPaste: NSObject {
  static let shared = KeyboardPaste()

  /// Канал `net.iperon.messenger/files` (MediaFiles): событие `keyboardPaste`,
  /// флаг `setKeyboardPaste`.
  private static var channel: FlutterMethodChannel?

  /// Каталог для файлов вставки, пока поле чата активно; `nil` — выключено.
  private static var activeDir: URL?

  private static var installed = false

  /// Оригинальные реализации движка (первый аргумент IMP — receiver, второй —
  /// `_cmd` вызываемого метода).
  private typealias CanPerform = @convention(c) (AnyObject, Selector, Selector, Any?) -> Bool
  private typealias Paste = @convention(c) (AnyObject, Selector, Any?) -> Void
  private static var originalCanPerform: CanPerform?
  private static var originalPaste: Paste?

  func install(channel: FlutterMethodChannel) {
    Self.channel = channel
    guard !Self.installed, let field = NSClassFromString("FlutterTextInputView"),
          let canPerform = class_getInstanceMethod(field, #selector(UIResponder.canPerformAction(_:withSender:))),
          let paste = class_getInstanceMethod(field, #selector(UIResponder.paste(_:))),
          let ourCanPerform = class_getInstanceMethod(Self.self, #selector(KeyboardPaste.iperonCanPerformAction(_:withSender:))),
          let ourPaste = class_getInstanceMethod(Self.self, #selector(KeyboardPaste.iperonPaste(_:)))
    else { return }
    Self.installed = true
    Self.originalCanPerform = unsafeBitCast(method_getImplementation(canPerform), to: CanPerform.self)
    Self.originalPaste = unsafeBitCast(method_getImplementation(paste), to: Paste.self)
    method_setImplementation(canPerform, method_getImplementation(ourCanPerform))
    method_setImplementation(paste, method_getImplementation(ourPaste))
  }

  /// Dart включил (каталог для файлов) или выключил (`nil`) активное поле чата.
  func setActive(_ dir: String?) {
    Self.activeDir = dir.map(URL.init(fileURLWithPath:))
  }

  // MARK: - Подменённые методы

  @objc func iperonCanPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    if Self.activeDir != nil, action == #selector(UIResponder.paste(_:)), MediaFiles.clipboardHasMedia() {
      return true
    }
    // Не поле чата / не вставка / вложений нет — как умеет движок.
    return Self.originalCanPerform?(self, #selector(UIResponder.canPerformAction(_:withSender:)), action, sender) ?? false
  }

  @objc func iperonPaste(_ sender: Any?) {
    guard let dir = Self.activeDir, MediaFiles.clipboardHasMedia() else {
      // Не поле чата / вложений нет — вставка текста, как умеет движок.
      // Типы буфера — в журнал и на этом пути (метаданные без чтения
      // содержимого): видно, что перехват пропущен и что лежало в буфере.
      if Self.activeDir != nil, let itemTypes = UIPasteboard.general.types(forItemSet: nil) {
        Self.logPaste("text", itemTypes.map { $0.sorted().joined(separator: " | ") }.joined(separator: " ;; "))
      }
      Self.originalPaste?(self, #selector(UIResponder.paste(_:)), sender)
      return
    }
    // Буфер читаем синхронно здесь, в пользовательском действии вставки;
    // файлы и событие в Dart — в фоне, тап не ждёт. Поколение буфера — до
    // чтения: по нему поймём, что содержимое сменилось, пока разбирали.
    let changeCount = UIPasteboard.general.changeCount
    let items = UIPasteboard.general.items
    let stamp = Int(Date().timeIntervalSince1970 * 1000)
    DispatchQueue.global(qos: .userInitiated).async {
      let types = items.map { $0.keys.sorted().joined(separator: " | ") }.joined(separator: " ;; ")
      // Заметка без строки (rich-контейнер без plain text): детекция по
      // метаданным здесь, парсинг кандидатов по очереди и подмена буфера —
      // на главном потоке (HTML-импорт NSAttributedString вне main
      // время́тся), движок вставит текст как обычную вставку (план 36).
      if let groups = MediaFiles.noteTextSources(from: items) {
        DispatchQueue.main.async {
          Self.logPaste("note", types)
          // Поле могло потерять фокус за время разбора — вставляем только
          // в активное, иначе текст ушёл бы в чужое поле или в никуда
          // (в рантайме self — FlutterTextInputView, UIResponder).
          guard (self as! UIResponder).isFirstResponder else { return }
          // По элементу буфера — первый успешный из RTF → HTML → RTFD → HTML
          // из webarchive; не удалось из каждого — откат к штатным файлам.
          var texts: [String] = []
          for candidates in groups {
            var text: String?
            for candidate in candidates {
              if let parsed = MediaFiles.noteText(data: candidate.data, format: candidate.format) {
                text = parsed
                break
              }
            }
            guard let text else {
              texts = []
              break
            }
            texts.append(text)
          }
          guard !texts.isEmpty else {
            NSLog("media files: keyboard paste note text failed")
            DispatchQueue.global(qos: .userInitiated).async {
              let pasted = MediaFiles.extract(items, into: dir, stamp: stamp)
              DispatchQueue.main.async {
                Self.channel?.invokeMethod("keyboardPaste", arguments: pasted)
              }
            }
            return
          }
          let text = texts.joined(separator: "\n")
          // Буфер сменился, пока разбирали, — не затираем новое содержимое
          // текстом старого.
          guard UIPasteboard.general.changeCount == changeCount else { return }
          NSLog("media files: keyboard paste note text %lu chars", text.count)
          UIPasteboard.general.string = text
          Self.originalPaste?(self, #selector(UIResponder.paste(_:)), sender)
        }
        return
      }
      let pasted = MediaFiles.extract(items, into: dir, stamp: stamp)
      DispatchQueue.main.async {
        Self.logPaste("files \(pasted.count)", types)
        Self.channel?.invokeMethod("keyboardPaste", arguments: pasted)
      }
    }
  }

  /// Состав буфера в журнал: NSLog — для Console, событие в Dart — для
  /// экспортируемого журнала (строка целиком). Только с главного потока.
  private static func logPaste(_ path: String, _ types: String) {
    let line = "media files: keyboard paste \(path): \(types)"
    NSLog("%@", line)
    channel?.invokeMethod("pasteboardTypes", arguments: line)
  }
}
