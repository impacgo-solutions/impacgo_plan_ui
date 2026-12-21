/// Non-web platforms: no-op. Callers should check `kIsWeb` before calling
/// this and show an appropriate message instead — there's no browser
/// download surface to trigger here.
void downloadBytes(List<int> bytes, String filename, {String mimeType = 'application/pdf'}) {}
