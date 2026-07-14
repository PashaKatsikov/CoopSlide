import 'package:flutter/material.dart';

import '../lens/insight.dart';
import 'slide_button.dart';

/// Shown when the device has no connection.  The background image already
/// contains all text and imagery; we only overlay a single Retry button.
///
/// Landscape intentionally does NOT use SafeArea — camera-cutout insets on
/// the long edge would shift the button off horizontal centre.
class NoNetPage extends StatefulWidget {
  const NoNetPage({super.key, required this.onRetryBuild});

  final WidgetBuilder onRetryBuild;

  @override
  State<NoNetPage> createState() => _NoNetPageState();
}

class _NoNetPageState extends State<NoNetPage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Insight.screen('offline');
  }

  Future<void> _retry() async {
    Insight.event('offline_retry');
    if (_busy) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.onRetryBuild),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final bool landscape = mq.orientation == Orientation.landscape;
    final Size size = mq.size;

    final String bg = landscape
        ? 'assets/Horizontal_Nowifi_Screen.webp'
        : 'assets/Vertical_Nowifi_Screen.webp';

    // Button sits in the lower quarter of the screen.
    final double btnBottom = size.height * (landscape ? 0.08 : 0.08);
    final double btnWidth =
        landscape ? size.width * 0.30 : size.width * 0.60;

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
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Color(0xFFFFA630)),
                      ),
                    )
                  : SlidePillBtn(
                      label: 'RETRY',
                      width: btnWidth,
                      onTap: _retry,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
