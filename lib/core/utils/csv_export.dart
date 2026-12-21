import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../widgets/toast/toast_service.dart';
import 'file_save.dart';

/// Builds a CSV from [headers] + [rows] and saves it — a browser download
/// on web, the native "Save as" dialog elsewhere (see saveFileBytes).
/// Written as UTF-8 with a BOM and CRLF line endings, so Excel opens it
/// directly with ₹ / accented names intact and one record per row.
/// Silently does nothing if the user cancels the save dialog.
Future<void> exportCsv({
  required BuildContext context,
  required String suggestedFileName,
  required List<String> headers,
  required List<List<String>> rows,
}) async {
  final buffer = StringBuffer('﻿')..write('${headers.map(_csvField).join(',')}\r\n');
  for (final row in rows) {
    buffer.write('${row.map(_csvField).join(',')}\r\n');
  }

  try {
    final savedTo = await saveFileBytes(
      bytes: Uint8List.fromList(utf8.encode(buffer.toString())),
      fileName: datedFileName(suggestedFileName),
      mimeType: 'text/csv;charset=utf-8',
      extension: 'csv',
    );
    if (savedTo != null && context.mounted) {
      ToastService.show(
        context,
        savedTo == 'Downloads'
            ? 'CSV downloaded (${rows.length} ${rows.length == 1 ? 'row' : 'rows'})'
            : 'Exported to $savedTo',
      );
    }
  } catch (_) {
    if (context.mounted) {
      ToastService.show(context, "Couldn't save the export.");
    }
  }
}

final _numberLike = RegExp(r'^[+-]?[\d\s().,-]+$');

String _csvField(String value) {
  // Also guards against spreadsheet formula injection: a cell starting
  // with = + - @ is prefixed with ' so Excel shows it as text.
  var v = value;
  // Plain numbers / phone numbers ("+91 98660 22060", "-500") are left as-is.
  if (v.isNotEmpty && '=+-@'.contains(v[0]) && !_numberLike.hasMatch(v)) {
    v = "'$v";
  }
  if (v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r')) {
    return '"${v.replaceAll('"', '""')}"';
  }
  return v;
}
