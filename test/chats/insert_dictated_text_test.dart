import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messenger/screens/chats/chat_common.dart';

void main() {
  TextEditingController controllerOf(String text, [TextSelection? selection]) =>
      TextEditingController.fromValue(TextEditingValue(text: text, selection: selection ?? TextSelection.collapsed(offset: -1)));

  test('курсор в середине — вставка в позицию курсора', () {
    final input = controllerOf('AB', const TextSelection.collapsed(offset: 1));

    insertDictatedText(input, 'XY');

    expect(input.text, 'AXYB');
    expect(input.selection, const TextSelection.collapsed(offset: 3));
  });

  test('поле не в фокусе (выделение недействительно) — дописать в конец', () {
    final input = controllerOf('AB');

    insertDictatedText(input, 'XY');

    expect(input.text, 'ABXY');
    expect(input.selection, const TextSelection.collapsed(offset: 4));
  });

  test('выделенный диапазон заменяется', () {
    final input = controllerOf('ABCD', const TextSelection(baseOffset: 1, extentOffset: 3));

    insertDictatedText(input, 'X');

    expect(input.text, 'AXD');
    expect(input.selection, const TextSelection.collapsed(offset: 2));
  });

  test('пустое поле — текст появляется целиком', () {
    final input = controllerOf('');

    insertDictatedText(input, 'Привет');

    expect(input.text, 'Привет');
    expect(input.selection, const TextSelection.collapsed(offset: 6));
  });
}
