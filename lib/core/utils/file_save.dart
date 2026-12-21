import 'dart:typed_data';

import 'file_download.dart';

/// Saves [bytes] as [fileName] through a normal browser download (the Plan
/// module is a Flutter web app). Returns where the file went.
Future<String?> saveFileBytes({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  required String extension,
}) async {
  final name = fileName.toLowerCase().endsWith('.$extension') ? fileName : '$fileName.$extension';
  downloadBytes(bytes, name, mimeType: mimeType);
  return 'Downloads';
}

/// `forecast_report` + today -> `forecast_report_2026-12-09`, so repeated
/// exports don't overwrite each other in the Downloads folder.
String datedFileName(String base) {
  final now = DateTime.now();
  final stamp = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final stem = base.replaceAll(RegExp(r'\.(csv|pdf)$', caseSensitive: false), '');
  return '${stem}_$stamp';
}
