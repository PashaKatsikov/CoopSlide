import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../foil/bell_prompt_page.dart';
import '../foil/content_portal.dart';
import '../foil/no_net_page.dart';
import '../lens/insight.dart';
import '../pen/gate_wire.dart';
import '../pen/net_probe.dart';
import '../pen/push_bell.dart';
import '../pen/slide_store.dart';
import '../pen/trail_reader.dart';
import '../schema/route_fate.dart';
import '../schema/verdict_packet.dart';
import '../screens/menu_screen.dart';

/// Single startup screen. Shows the loading artwork with a progress bar
/// and animated "Loading…" caption while it resolves attribution and
/// queries the gate, then routes to either the WebView (gray) or the
/// native menu (white).
///
/// Direct implementation of the state machine documented in
/// .cursor/rules/android_gray_guide.md §"Gray Flow State Machine".
///
/// First-launch UX invariant: on offline first launch (OneLink install
/// with Wi-Fi disabled) the offline page is shown on frame 1 BEFORE
/// AppsFlyer is even initialised. Retry rebuilds this widget which
/// restarts the full pipeline from initState.
class BootStage extends StatefulWidget {
  const BootStage({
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
  State<BootStage> createState() => _BootStageState();
}

class _BootStageState extends State<BootStage>
    with SingleTickerProviderStateMixin {
  double _fill = 0.05;
  bool _handed = false;
  late final AnimationController _dots;

  @override
  void initState() {
    super.initState();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    widget.bell.onTokenSpin = _repost;
    Insight.screen('loading');
    _drive();
  }

  @override
  void dispose() {
    widget.bell.onTokenSpin = null;
    _dots.dispose();
    super.dispose();
  }

  void _bump(double v) {
    if (mounted) setState(() => _fill = v);
  }

  Future<void> _drive() async {
    await widget.bell.arm();
    _bump(0.2);

    switch (widget.store.readFate()) {
      case RouteFate.arcade:
        await _goNative(initial: 0.4);
        break;
      case RouteFate.portal:
        await _resumePortal();
        break;
      case RouteFate.blank:
        await _firstRun();
        break;
    }
  }

  Future<void> _firstRun() async {
    if (!await widget.probe.reachable()) {
      _goOffline();
      return;
    }
    _bump(0.4);

    await widget.trail.light();
    await Future.wait<void>(<Future<void>>[
      widget.trail.waitInstall(),
      widget.trail.waitDeepLink(),
    ]);
    _bump(0.7);

    final VerdictPacket verdict = await _ask();
    if (verdict.approved && verdict.hasDestination) {
      await widget.store.writeFate(RouteFate.portal);
      _bump(1.0);
      await _settle();
      _goPortal(verdict.destination!);
    } else {
      await widget.store.writeFate(RouteFate.arcade);
      await _goNative(initial: 0.85);
    }
  }

  Future<void> _resumePortal() async {
    if (!await widget.probe.reachable()) {
      _bump(1.0);
      _goOffline();
      return;
    }
    _bump(0.4);

    // Pending push link wins over everything.
    final String? hop = await widget.store.claimHop();
    if (hop != null) {
      Insight.event('route_push_link');
      _bump(1.0);
      await _settle();
      _goPortal(hop);
      return;
    }

    final String? cached = await widget.store.readCachedDest();

    await widget.trail.light();
    await Future.wait<void>(<Future<void>>[
      widget.trail.waitInstall(seconds: 10),
      widget.trail.waitDeepLink(),
    ]);
    _bump(0.7);

    final VerdictPacket verdict = await _ask();
    _bump(1.0);
    await _settle();

    if (verdict.approved && verdict.hasDestination) {
      _goPortal(verdict.destination!);
    } else if (cached != null) {
      Insight.event('route_cached_link');
      _goPortal(cached);
    } else {
      _goOffline();
    }
  }

  Future<VerdictPacket> _ask() async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.trail.buildGateBody(
      locale: locale,
      pushToken: widget.bell.token,
    );

    Insight.identify(
      body['af_id']?.toString(),
      tags: {
        'af_status': body['af_status']?.toString() ?? '',
        'media_source': body['media_source']?.toString() ?? '',
        'campaign': body['campaign']?.toString() ?? '',
        'os': body['os']?.toString() ?? '',
        'locale': body['locale']?.toString() ?? '',
      },
    );

    return widget.gate.ping(body);
  }

  void _repost(String token) async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.trail.buildGateBody(
      locale: locale,
      pushToken: token,
    );
    widget.gate.ping(body);
  }

  Future<void> _settle() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  Future<void> _goNative({required double initial}) async {
    _bump(initial);
    Insight.tag('run_mode', 'native');
    Insight.event('route_native');
    // Native menu leads into gameplay which is portrait-only.
    await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    _bump(1.0);
    await _settle();
    if (_handed || !mounted) return;
    _handed = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MenuScreen()),
    );
  }

  void _goPortal(String link) {
    if (_handed || !mounted) return;
    _handed = true;
    Insight.tag('run_mode', 'web');
    Insight.event('route_web');
    if (widget.store.shouldPromptForBell()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => BellPromptPage(
            store: widget.store,
            bell: widget.bell,
            probe: widget.probe,
            destination: link,
          ),
        ),
      );
    } else {
      // Returning user — classify push permission state without showing prompt.
      Insight.tag(
        'notif_permission',
        widget.store.isBellAllowed()
            ? 'granted'
            : widget.store.isBellBlockedByOs()
                ? 'os_denied'
                : 'snoozed',
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ContentPortal(
            entry: link,
            store: widget.store,
            bell: widget.bell,
            probe: widget.probe,
          ),
        ),
      );
    }
  }

  void _goOffline() {
    if (_handed || !mounted) return;
    _handed = true;
    Insight.event('route_offline');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => NoNetPage(
          onRetryBuild: (_) => BootStage(
            store: widget.store,
            probe: widget.probe,
            trail: widget.trail,
            gate: widget.gate,
            bell: widget.bell,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final bool landscape = mq.orientation == Orientation.landscape;
    final Size size = mq.size;
    final String bg = landscape
        ? 'assets/hor_loading.jpg'
        : 'assets/vertical_loading.jpg';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF2E211B),
        body: IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(bg, fit: BoxFit.cover, width: size.width, height: size.height),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.40),
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    36,
                    0,
                    36,
                    landscape ? size.height * 0.08 : size.height * 0.10,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      AnimatedBuilder(
                        animation: _dots,
                        builder: (BuildContext ctx, Widget? _) {
                          final int n = (_dots.value * 4).floor() % 4;
                          return Text(
                            'Loading${'.' * n}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                              height: 1.0,
                              shadows: <Shadow>[
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      _FillBar(fill: _fill),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FillBar extends StatelessWidget {
  const _FillBar({required this.fill});
  final double fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fill.clamp(0.0, 1.0),
          heightFactor: 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFFFFE066), Color(0xFFFFA630)],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFFFFA630).withValues(alpha: 0.55),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
