import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../setup/hidden_keys.dart';

/// HTTP client wearing a real device user-agent. A default Dart UA is an
/// obvious fingerprint; both the gate POST and the WebView must use the
/// same forged string so partner backends see a consistent session.
class SneakClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  String _agent = 'Mozilla/5.0';

  String get agent => _agent;

  /// Reads device info and assembles the user-agent. Call once in main().
  Future<void> warm() async {
    final String chrome = _defaulted(peekChromeTag(), '149.0.0.0');
    final String webkit = _defaulted(peekWebkitTag(), '537.36');

    try {
      final DeviceInfoPlugin di = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final AndroidDeviceInfo a = await di.androidInfo;
        final String buildTag = a.display.isNotEmpty ? a.display : a.id;
        _agent = 'Mozilla/5.0 (Linux; Android ${a.version.release}; '
            '${a.brand} ${a.model} Build/$buildTag) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/$webkit';
      } else if (Platform.isIOS) {
        final IosDeviceInfo i = await di.iosInfo;
        final String os = i.systemVersion.replaceAll('.', '_');
        _agent = 'Mozilla/5.0 (iPhone; CPU iPhone OS $os like Mac OS X) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Version/${i.systemVersion} Mobile/15E148 Safari/$webkit';
      }
    } catch (_) {
      _agent = 'Mozilla/5.0 (Linux; Android 14; Pixel 8 Build/UD1A) '
          'AppleWebKit/$webkit (KHTML, like Gecko) '
          'Chrome/$chrome Mobile Safari/$webkit';
    }
  }

  static String _defaulted(String v, String fallback) =>
      v.isNotEmpty ? v : fallback;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _agent);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

/// Shared instance used by every networking helper in the shell.
final SneakClient sneakClient = SneakClient();
