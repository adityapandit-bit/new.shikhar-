import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<void> downloadFile(String filename, String mimeType, List<int> bytes) async {
  final blob = web.Blob([Uint8List.fromList(bytes).toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final objectUrl = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = objectUrl
    ..download = filename;
  web.document.body!.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.window.setTimeout((() => web.URL.revokeObjectURL(objectUrl)).toJS, 30000.toJS);
}

Future<void> copyText(String value) async {
  await _writeClipboard(value).toDart;
}

@JS('navigator.clipboard.writeText')
external JSPromise<JSAny?> _writeClipboard(String text);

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
