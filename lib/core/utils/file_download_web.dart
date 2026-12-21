import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Web-only implementation — triggers a real browser download by creating
/// an object URL for [bytes] and clicking a throwaway anchor tag. Standard
/// Flutter-web file-save idiom (there is no native save dialog on web).
/// Uses package:web (FE-07), so it also works in wasm builds.
void downloadBytes(List<int> bytes, String filename, {String mimeType = 'application/pdf'}) {
  final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  final blob = web.Blob(
    <JSAny>[data.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  // Revoking in the same tick can cancel the download before the browser
  // has read the blob (seen in Chrome) -- give it time first.
  Future<void>.delayed(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
}
