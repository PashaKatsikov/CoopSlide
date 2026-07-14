import 'package:flutter/material.dart';

import '../lens/insight.dart';
import '../pen/net_probe.dart';
import '../pen/push_bell.dart';
import '../pen/slide_store.dart';
import '../setup/coop_hub.dart';
import 'content_portal.dart';
import 'slide_button.dart';

/// Push opt-in screen shown once before the WebView.
/// The background image already contains all text/imagery; we only overlay
/// the action buttons.
///
/// Portrait  : Skip (ghost) below Accept (pill), column layout.
/// Landscape : Accept on the left, Skip on the right, same width — row layout.
///
/// Intentionally does NOT use SafeArea — camera-cutout insets on the long
/// edge would shift buttons off horizontal centre.
class BellPromptPage extends StatefulWidget {
  const BellPromptPage({
    super.key,
    required this.store,
    required this.bell,
    required this.probe,
    required this.destination,
  });

  final SlideStore store;
  final PushBell bell;
  final NetProbe probe;
  final String destination;

  @override
  State<BellPromptPage> createState() => _BellPromptPageState();
}

class _BellPromptPageState extends State<BellPromptPage> {
  @override
  void initState() {
    super.initState();
    Insight.screen('push_invite');
  }

  Future<void> _accept() async {
    Insight.event('push_invite_accept');
    final bool granted = await widget.bell.askPermission();
    Insight.tag('notif_permission', granted ? 'granted' : 'denied');
    Insight.event(granted ? 'push_granted' : 'push_denied');
    if (!granted) await widget.store.writeInvitePause(_cooldownTarget());
    if (mounted) _forward();
  }

  Future<void> _skip() async {
    Insight.event('push_invite_skip');
    Insight.tag('notif_permission', 'skipped');
    await widget.store.writeInvitePause(_cooldownTarget());
    if (mounted) _forward();
  }

  int _cooldownTarget() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 +
      CoopHub.pushInviteCooldownSeconds;

  void _forward() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ContentPortal(
          entry: widget.destination,
          store: widget.store,
          bell: widget.bell,
          probe: widget.probe,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final Size size = mq.size;
    final bool landscape = mq.orientation == Orientation.landscape;

    final String bg = landscape
        ? 'assets/Horizontal_Notifications_Screen.webp'
        : 'assets/Vertical_Notifications_Screen.webp';

    final double btnBottom = size.height * (landscape ? 0.08 : 0.08);
    final double btnWidth =
        landscape ? size.width * 0.28 : size.width * 0.62;

    final Widget buttons = landscape
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SlidePillBtn(
                label: 'ACCEPT',
                width: btnWidth,
                compact: true,
                onTap: _accept,
              ),
              const SizedBox(width: 20),
              SlideGhostBtn(
                label: 'SKIP',
                width: btnWidth,
                compact: true,
                onTap: _skip,
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SlidePillBtn(
                label: 'ACCEPT',
                width: btnWidth,
                onTap: _accept,
              ),
              const SizedBox(height: 14),
              SlideGhostBtn(
                label: 'SKIP',
                width: btnWidth,
                onTap: _skip,
              ),
            ],
          );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(bg, fit: BoxFit.cover, width: size.width, height: size.height),
          Positioned(
            left: 0,
            right: 0,
            bottom: btnBottom,
            child: Center(child: buttons),
          ),
        ],
      ),
    );
  }
}
