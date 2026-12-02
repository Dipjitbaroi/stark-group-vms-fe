import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

@JS('Blob')
external JSFunction get _blobConstructor;

@JS('URL.createObjectURL')
external String _createObjectUrl(JSObject blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

@JS('document.createElement')
external JSObject _createElement(String tag);

@JS('document.body')
external JSObject? get _documentBody;

void _triggerAnchorDownload(String href, String fileName, {bool openInNewTab = false}) {
  final anchor = _createElement('a');
  anchor.setProperty('href'.toJS, href.toJS);
  anchor.setProperty('download'.toJS, fileName.toJS);
  if (openInNewTab) {
    anchor.setProperty('target'.toJS, '_blank'.toJS);
    anchor.setProperty('rel'.toJS, 'noopener noreferrer'.toJS);
  }
  final body = _documentBody;
  body?.callMethod<JSAny?>('appendChild'.toJS, anchor);
  anchor.callMethod<JSAny?>('click'.toJS);
  body?.callMethod<JSAny?>('removeChild'.toJS, anchor);
}

void _downloadBytes(Uint8List bytes, String fileName) {
  final blob = _blobConstructor.callAsConstructor<JSObject>(
    <JSAny>[bytes.toJS].toJS,
  );
  final objectUrl = _createObjectUrl(blob);
  _triggerAnchorDownload(objectUrl, fileName);
  Future<void>.delayed(
    const Duration(seconds: 2),
    () => _revokeObjectUrl(objectUrl),
  );
}

String _cloudinaryAttachmentUrl(String rawUrl) {
  final lower = rawUrl.toLowerCase();
  if (lower.contains('res.cloudinary.com') &&
      rawUrl.contains('/upload/') &&
      !rawUrl.contains('/s--') &&
      !rawUrl.contains('fl_attachment')) {
    return rawUrl.replaceFirst('/upload/', '/upload/fl_attachment/');
  }
  return rawUrl;
}

Future<bool> downloadAttachmentFile({
  String? url,
  Uint8List? localBytes,
  required String fileName,
}) async {
  if (localBytes != null && localBytes.isNotEmpty) {
    _downloadBytes(localBytes, fileName);
    return true;
  }

  final trimmed = url?.trim() ?? '';
  if (trimmed.isEmpty) return false;

  try {
    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final response = await http.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          response.bodyBytes.isNotEmpty) {
        _downloadBytes(response.bodyBytes, fileName);
        return true;
      }
    }
  } catch (_) {
    // Fallback to direct anchor/Cloudinary attachment download when CORS blocks fetch.
  }

  _triggerAnchorDownload(
    _cloudinaryAttachmentUrl(trimmed),
    fileName,
    openInNewTab: true,
  );
  return true;
}
