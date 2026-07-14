import 'package:flutter/material.dart';

import '../pen/gate_wire.dart';
import '../pen/net_probe.dart';
import '../pen/push_bell.dart';
import '../pen/slide_store.dart';
import '../pen/trail_reader.dart';
import '../setup/coop_hub.dart';
import 'boot_stage.dart';

/// Root widget. Owns the long-lived bridges and hands them to the boot
/// stage router.
class RootApp extends StatelessWidget {
  const RootApp({
    super.key,
    required this.store,
    required this.probe,
    required this.trail,
    required this.gate,
    required this.bell,
  });

  final SlideStore store;
  final NetProbe probe;
  final TrailReader trail;
  final GateWire gate;
  final PushBell bell;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: CoopHub.displayName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF5B301)),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: BootStage(
        store: store,
        probe: probe,
        trail: trail,
        gate: gate,
        bell: bell,
      ),
    );
  }
}
