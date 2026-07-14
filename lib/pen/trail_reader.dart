import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../setup/coop_hub.dart';
import '../setup/hidden_keys.dart';
import 'sneak_client.dart';

/// AppsFlyer install attribution + deep link collector.
///
/// Fold-in order: install-conversion payload (raw), deep-link click event
/// (putIfAbsent), app-open attribution (putIfAbsent), then device-side
/// fields appended last (they overwrite duplicates by design).
///
/// Organic false-positive guard: AppsFlyer sometimes reports
/// af_status == "Organic" on the first conversion callback for genuinely
/// paid installs. When that happens we wait a few seconds and re-query
/// the GCD endpoint to obtain the real attribution.
///
/// When no dev key is configured yet, the reader short-circuits — the
/// install-data future completes immediately with an empty map so the
/// shell does not stall for 30s before falling back to the game.
class TrailReader {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _install;
  Map<String, dynamic>? _deepLink;
  Map<String, dynamic>? _appOpen;

  final Completer<Map<String, dynamic>> _installReady =
      Completer<Map<String, dynamic>>();
  final Completer<void> _deepLinkReady = Completer<void>();

  bool _lit = false;

  Future<void> light() async {
    if (_lit) return;
    _lit = true;

    final String devKey = CoopHub.attributionKey;
    if (devKey.isEmpty) {
      _finishInstall(<String, dynamic>{});
      _finishDeepLink();
      return;
    }

    final AppsFlyerOptions opts = AppsFlyerOptions(
      afDevKey: devKey,
      appId: CoopHub.appStoreNumericId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );

    final AppsflyerSdk sdk = AppsflyerSdk(opts);
    _sdk = sdk;

    sdk.onInstallConversionData((dynamic res) async {
      final Map<String, dynamic> payload = _flatten(res);
      final String? status = payload['af_status']?.toString();
      if (status == 'Organic') {
        await Future<void>.delayed(
          Duration(seconds: CoopHub.organicRecheckSeconds),
        );
        final Map<String, dynamic>? refresh = await _gcdRefresh();
        _install = refresh ?? payload;
      } else {
        _install = payload;
      }
      _finishInstall(_install ?? <String, dynamic>{});
    });

    sdk.onAppOpenAttribution((dynamic res) {
      _appOpen = _flatten(res);
    });

    sdk.onDeepLinking((DeepLinkResult r) {
      final Map<String, dynamic>? click = r.deepLink?.clickEvent;
      if (click != null) {
        _deepLink = Map<String, dynamic>.from(click);
      }
      _finishDeepLink();
    });

    try {
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (_) {
      _finishInstall(<String, dynamic>{});
      _finishDeepLink();
    }
  }

  Future<Map<String, dynamic>> waitInstall({int seconds = 30}) {
    return _installReady.future.timeout(
      Duration(seconds: seconds),
      onTimeout: () => <String, dynamic>{},
    );
  }

  Future<void> waitDeepLink() {
    return _deepLinkReady.future
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  }

  Future<String?> readUid() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Assembles the flat JSON body posted to the gate endpoint. Every
  /// attribution field from AppsFlyer is forwarded verbatim; device-side
  /// fields (§3 of the config contract) are appended last.
  Future<Map<String, dynamic>> buildGateBody({
    required String locale,
    String? pushToken,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};

    if (_install != null) body.addAll(_install!);
    _deepLink?.forEach(
      (String k, dynamic v) => body.putIfAbsent(k, () => v),
    );
    _appOpen?.forEach(
      (String k, dynamic v) => body.putIfAbsent(k, () => v),
    );

    body['af_id'] = await readUid() ?? '';
    body['bundle_id'] = CoopHub.packageId;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = CoopHub.marketId;
    body['locale'] = locale;

    // Never send push_token/firebase_project_id as null or "" — omit them.
    if (pushToken != null && pushToken.isNotEmpty) {
      body['push_token'] = pushToken;
    }
    final String project = CoopHub.messagingProject;
    if (project.isNotEmpty) {
      body['firebase_project_id'] = project;
    }

    if (kDebugMode) {
      debugPrint('[TrailReader] gate body: ${jsonEncode(body)}');
    }
    return body;
  }

  Future<Map<String, dynamic>?> _gcdRefresh() async {
    try {
      final String? deviceId = await readUid();
      if (deviceId == null) return null;
      final String appId = Platform.isIOS
          ? CoopHub.appStoreNumericId
          : CoopHub.packageId;
      final String url = peekGcdUrl(appId, deviceId);
      if (url.isEmpty) return null;

      final dynamic response = await sneakClient
          .get(
            Uri.parse(url),
            headers: <String, String>{
              'authorization': 'Bearer ${CoopHub.attributionKey}',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  void _finishInstall(Map<String, dynamic> data) {
    if (!_installReady.isCompleted) _installReady.complete(data);
  }

  void _finishDeepLink() {
    if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
  }

  static Map<String, dynamic> _flatten(dynamic res) {
    if (res is! Map) return <String, dynamic>{};
    final dynamic inner = res['payload'] ?? res['data'] ?? res;
    if (inner is Map) {
      return inner.map(
        (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
      );
    }
    return <String, dynamic>{};
  }
}
