import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The app brings no font with emoji, so one in a text shows as an empty box.
final _emoji = RegExp(
  r'[\p{Extended_Pictographic}\u{1F1E6}-\u{1F1FF}\u{1F3FB}-\u{1F3FF}\u{FE0F}\u{200D}]',
  unicode: true,
);

void main() {
  test('no source file of the app contains an emoji', () {
    final found = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart'))
          for (final (i, line) in file.readAsLinesSync().indexed)
            if (_emoji.hasMatch(line)) '${file.path}:${i + 1}: ${line.trim()}',
    ];
    expect(found, isEmpty);
  });
}
