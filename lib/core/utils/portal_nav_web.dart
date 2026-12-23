import 'package:web/web.dart' as web;

/// Sends this tab to [url].
void navigateTo(String url) => web.window.location.assign(url);
