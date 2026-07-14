import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'lens/insight.dart';
import 'orbit/root_app.dart';
import 'pen/gate_wire.dart';
import 'pen/net_probe.dart';
import 'pen/push_bell.dart';
import 'pen/slide_store.dart';
import 'pen/sneak_client.dart';
import 'pen/trail_reader.dart';

// Bootstrap. Order matters:
//   1. Widgets binding — required before any plugin call.
//   2. Firebase + AppCheck (best-effort) — the project ships without
//      google-services.json until credentials land; failures here must
//      never block startup. Native game path works regardless.
//   3. Orientation whitelist — all four are enabled so the loading and
//      WebView screens rotate freely. Native menu re-locks to portrait
//      in BootStage._goNative.
//   4. Status-bar transparent + light icons — loading artwork edge-to-edge.
//   5. sneakClient.warm() — builds the forged device UA used by both the
//      gate HTTP call and the WebView.
//   6. store.ignite() — reads SharedPreferences into memory so the first
//      frame of BootStage decides the route synchronously.
//   7. ClarityWidget wraps RootApp — session replay starts from frame 1.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  } catch (_) {}

  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  await sneakClient.warm();

  final SlideStore store = SlideStore();
  await store.ignite();

  final NetProbe probe = NetProbe();
  final TrailReader trail = TrailReader();
  final GateWire gate = GateWire(store);
  final PushBell bell = PushBell(store);

  runApp(ClarityWidget(
    clarityConfig: Insight.config,
    app: RootApp(
      store: store,
      probe: probe,
      trail: trail,
      gate: gate,
      bell: bell,
    ),
  ));
}
