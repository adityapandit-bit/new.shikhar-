import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/core/utils/file_export_native.dart';

void main() {
  test('downloads preserve existing files and use unique names', () async {
    final directory = await Directory.systemTemp.createTemp('shikhar-export-test-');
    addTearDown(() => directory.delete(recursive: true));
    final first = await saveUniqueDownload(directory, 'chapter.pdf', [1, 2]);
    final second = await saveUniqueDownload(directory, 'chapter.pdf', [3, 4]);
    expect(first.path, endsWith('chapter.pdf'));
    expect(second.path, endsWith('chapter (1).pdf'));
    expect(await first.readAsBytes(), [1, 2]);
    expect(await second.readAsBytes(), [3, 4]);
  });

  test('download names cannot introduce path separators', () async {
    final directory = await Directory.systemTemp.createTemp('shikhar-export-test-');
    addTearDown(() => directory.delete(recursive: true));
    final file = await saveUniqueDownload(directory, 'test/notes.pdf', [1]);
    expect(file.parent.path, directory.path);
    expect(file.path, endsWith('test_notes.pdf'));
  });
}
