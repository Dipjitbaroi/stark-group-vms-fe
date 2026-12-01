import 'dart:js_interop';

@JS('window.open')
external void _windowOpen(String url, String target);

bool openExternalUrl(String url) {
  _windowOpen(url, '_blank');
  return true;
}
