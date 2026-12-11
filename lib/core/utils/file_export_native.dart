import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';

Future<void> downloadFile(String filename, String mimeType, List<int> bytes) async {
  if (Platform.isWindows) {
    final directory = await getDownloadsDirectory();
    if (directory == null) {
      throw FileSystemException('Downloads folder is unavailable');
    }
    await saveUniqueDownload(directory, filename, bytes);
    return;
  }
  const channel = MethodChannel('shikhar/file_export');
  await channel.invokeMethod<void>('saveFile', {
    'filename': filename,
    'mimeType': mimeType,
    'bytes': Uint8List.fromList(bytes),
  });
}

Future<void> copyText(String value) => Clipboard.setData(ClipboardData(text: value));

String backupFilename() {
  final now = DateTime.now();
  return 'SHIKHAR-backup-${now.year}-${two(now.month)}-${two(now.day)}.json';
}

String two(int value) => value.toString().padLeft(2, '0');

Future<void> downloadJsonBackup(Map<String, dynamic> data) => downloadFile(
      backupFilename(),
      'application/json',
      utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
    );

/// Save without replacing an existing download. Exclusive creation also protects
/// against another export choosing the same name at the same time.
Future<File> saveUniqueDownload(Directory directory, String filename, List<int> bytes) async {
  final safeName = filename.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  final dot = safeName.lastIndexOf('.');
  final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
  final extension = dot > 0 ? safeName.substring(dot) : '';
  for (var index = 0; index < 10000; index++) {
    final suffix = index == 0 ? '' : ' ($index)';
    final file = File('${directory.path}${Platform.pathSeparator}$stem$suffix$extension');
    RandomAccessFile? handle;
    try {
      await file.create(exclusive: true);
    } on PathExistsException {
      continue;
    }
    try {
      handle = await file.open(mode: FileMode.write);
      await handle.writeFrom(bytes);
      await handle.close();
      return file;
    } catch (_) {
      await handle?.close();
      await file.delete();
      rethrow;
    }
  }
  throw FileSystemException('Too many files with this name', directory.path);
}
