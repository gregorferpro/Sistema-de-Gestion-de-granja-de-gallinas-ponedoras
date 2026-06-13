// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;

Completer<bool>? _mapsLoader;

Future<bool> ensureGoogleMapsWebLoaded({required String apiKey}) {
  if (_isGoogleMapsReady()) {
    return Future<bool>.value(true);
  }

  final key = apiKey.trim();
  if (!_looksLikeApiKey(key)) {
    return Future<bool>.value(false);
  }

  if (_mapsLoader != null) {
    return _mapsLoader!.future;
  }

  _mapsLoader = Completer<bool>();

  final existingScript =
      html.document.querySelector('script[data-google-maps-api="true"]')
          as html.ScriptElement?;

  if (existingScript == null) {
    final script = html.ScriptElement()
      ..type = 'text/javascript'
      ..async = true
      ..defer = true
      ..src = 'https://maps.googleapis.com/maps/api/js?key=$key'
      ..setAttribute('data-google-maps-api', 'true');

    script.onError.listen((_) {
      if (!(_mapsLoader?.isCompleted ?? true)) {
        _mapsLoader!.complete(false);
      }
    });

    html.document.head?.append(script);
  }

  _waitUntilGoogleMapsIsReady();
  return _mapsLoader!.future;
}

void _waitUntilGoogleMapsIsReady([int attempts = 0]) {
  if (_isGoogleMapsReady()) {
    if (!(_mapsLoader?.isCompleted ?? true)) {
      _mapsLoader!.complete(true);
    }
    return;
  }

  if (attempts >= 48) {
    if (!(_mapsLoader?.isCompleted ?? true)) {
      _mapsLoader!.complete(false);
    }
    return;
  }

  Future<void>.delayed(
    const Duration(milliseconds: 250),
    () => _waitUntilGoogleMapsIsReady(attempts + 1),
  );
}

bool _isGoogleMapsReady() {
  if (!js.context.hasProperty('google')) return false;
  final google = js.context['google'];
  if (google == null) return false;

  if (google is js.JsObject) {
    return google.hasProperty('maps');
  }
  return false;
}

bool _looksLikeApiKey(String raw) {
  if (raw.isEmpty) return false;
  final upper = raw.toUpperCase();
  if (upper.contains('YOUR_') ||
      upper.contains('TU_') ||
      upper.contains('CHANGE_ME') ||
      upper.contains('GOOGLE_MAPS_API_KEY')) {
    return false;
  }
  return raw.startsWith('AIza');
}
