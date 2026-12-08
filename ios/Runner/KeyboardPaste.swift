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
/// Подменяются два метода класса движка, найденного по имени: в класс
/// добавляются helper-селекторы с нашими реализациями, IMP меняются местами —
/// после обмена `canPerformAction:` и `paste:` на поле попадают в наш код, а
/// вызов helper внутри него — в оригинал движка. Ставится один раз в
/// MediaFiles.attach; подменённые методы — self это поле движка, своих
/// ivar не трогаем (только статика).
final class KeyboardPaste: NSObject {
  static let shared = KeyboardPaste()

  /// Канал `net.iperon.messenger/files` (MediaFiles): событие `keyboardPaste`,
  /// флаг `setKeyboardPaste`.
  private static var channel: FlutterMethodChannel?

  /// Каталог для файлов вставки, пока поле чата активно; `nil` — выключено.
  private static var activeDir: URL?

  private static var installed = false

  func install(channel: FlutterMethodChannel) {
    Self.channel = channel
    guard !Self.installed, let field = NSClassFromString("FlutterTextInputView") else { return }
    Self.installed = true
    Self.swizzle(field, original: #selector(UIResponder.canPerformAction(_:withSender:)), helper: #selector(KeyboardPaste.iperonCanPerformAction(_:withSender:)))
    Self.swizzle(field, original: #selector(UIResponder.paste(_:)), helper: #selector(KeyboardPaste.iperonPaste(_:)))
  }

  /// Dart включил (каталог для файлов) или выключил (`nil`) активное поле чата.
  func setActive(_ dir: String?) {
    Self.activeDir = dir.map(URL.init(fileURLWithPath:))
  }

  /// Добавить в класс [field] helper с нашей реализацией и обменять его IMP с
  /// оригиналом ([original]): после обмена [original] на поле зовёт наш метод,
  /// а вызов helper внутри него — оригинал движка.
  private static func swizzle(_ field: AnyClass, original: Selector, helper: Selector) {
    guard let originalMethod = class_getInstanceMethod(field, original),
          let ours = class_getInstanceMethod(Self.self, helper)
    else { return }
    class_addMethod(field, helper, method_getImplementation(ours), method_getTypeEncoding(ours))
    guard let helperMethod = class_getInstanceMethod(field, helper) else { return }
    method_exchangeImplementations(originalMethod, helperMethod)
  }

  // MARK: - Подменённые методы

  @objc func iperonCanPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    guard Self.activeDir != nil, action == #selector(UIResponder.paste(_:)), MediaFiles.clipboardHasMedia() else {
      // Не поле чата / не вставка / вложений нет — как умеет движок.
      return iperonCanPerformAction(action, withSender: sender)
    }
    return true
  }

  @objc func iperonPaste(_ sender: Any?) {
    guard let dir = Self.activeDir, MediaFiles.clipboardHasMedia() else {
      return iperonPaste(sender)
    }
    // Буфер читаем синхронно здесь, в пользовательском действии вставки;
    // файлы и событие в Dart — в фоне, тап не ждёт.
    let items = UIPasteboard.general.items
    let stamp = Int(Date().timeIntervalSince1970 * 1000)
    DispatchQueue.global(qos: .userInitiated).async {
      let pasted = MediaFiles.extract(items, into: dir, stamp: stamp)
      NSLog("media files: keyboard paste \(pasted.count)")
      DispatchQueue.main.async {
        Self.channel?.invokeMethod("keyboardPaste", arguments: pasted)
      }
    }
  }
}
