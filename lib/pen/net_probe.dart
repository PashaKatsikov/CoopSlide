import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// Whitelist for [reachable]. Includes VPN + Bluetooth + Other so a healthy
// tunnelled connection is not misread as offline (pitfalls §3).
const Set<ConnectivityResult> _liveTypes = <ConnectivityResult>{
  ConnectivityResult.wifi,
  ConnectivityResult.mobile,
  ConnectivityResult.ethernet,
  ConnectivityResult.vpn,
  ConnectivityResult.bluetooth,
  ConnectivityResult.other,
};

/// Thin connectivity helper. [reachable] performs a real DNS probe (not
/// just adapter state) so captive/limited networks read as offline.
class NetProbe {
  NetProbe({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> reachable() async {
    final List<ConnectivityResult> states =
        await _connectivity.checkConnectivity();
    if (!states.any(_liveTypes.contains)) return false;

    try {
      final List<InternetAddress> probe = await InternetAddress
          .lookup('cloudflare.com')
          .timeout(const Duration(seconds: 7));
      return probe.isNotEmpty && probe.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<List<ConnectivityResult>> get pulses =>
      _connectivity.onConnectivityChanged;
}
