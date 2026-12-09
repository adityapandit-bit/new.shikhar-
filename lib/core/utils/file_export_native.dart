import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

Future<void> downloadFile(String filename, String mimeType, List<int> bytes) async {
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
