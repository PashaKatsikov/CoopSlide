import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../schema/route_fate.dart';

/// Persistence layer. Plain flags live in SharedPreferences; URLs live
/// in encrypted secure storage. Keys are deliberately terse so they do
/// not reveal intent in a prefs dump.
class SlideStore {
  SlideStore({FlutterSecureStorage? secureBox})
      : _secureBox = secureBox ?? const FlutterSecureStorage();

  static const String _kFate = 'cs_route_v1';
  static const String _kCachedDest = 'cs_dest_blob';
  static const String _kDestTtl = 'cs_dest_ttl';
  static const String _kInvitePause = 'cs_invite_pause';
  static const String _kBellAllowed = 'cs_bell_allowed';
  static const String _kBellDenied = 'cs_bell_denied';
  static const String _kPendingHop = 'cs_hop_blob';

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _secureBox;

  Future<void> ignite() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Route memory ---------------------------------------------------------
  RouteFate readFate() => RouteFate.parse(_prefs.getString(_kFate));
  Future<void> writeFate(RouteFate fate) =>
      _prefs.setString(_kFate, fate.stamp());

  // Cached web destination ----------------------------------------------
  Future<String?> readCachedDest() => _secureBox.read(key: _kCachedDest);
  Future<void> writeCachedDest(String link) =>
      _secureBox.write(key: _kCachedDest, value: link);

  int? readDestTtl() => _prefs.getInt(_kDestTtl);
  Future<void> writeDestTtl(int unixSec) =>
      _prefs.setInt(_kDestTtl, unixSec);

  bool isDestStale() {
    final int? ttl = readDestTtl();
    if (ttl == null) return true;
    return _nowSec() >= ttl;
  }

  // Push permission state ------------------------------------------------
  bool isBellAllowed() => _prefs.getBool(_kBellAllowed) ?? false;
  Future<void> markBellAllowed(bool value) =>
      _prefs.setBool(_kBellAllowed, value);

  bool isBellBlockedByOs() => _prefs.getBool(_kBellDenied) ?? false;
  Future<void> markBellBlockedByOs() =>
      _prefs.setBool(_kBellDenied, true);

  int? readInvitePause() => _prefs.getInt(_kInvitePause);
  Future<void> writeInvitePause(int unixSec) =>
      _prefs.setInt(_kInvitePause, unixSec);

  bool shouldPromptForBell() {
    if (isBellAllowed()) return false;
    if (isBellBlockedByOs()) return false;
    final int? until = readInvitePause();
    if (until == null) return true;
    return _nowSec() >= until;
  }

  // One-time push hop ----------------------------------------------------
  Future<void> stashHop(String? link) async {
    if (link == null) {
      await _secureBox.delete(key: _kPendingHop);
    } else {
      await _secureBox.write(key: _kPendingHop, value: link);
    }
  }

  Future<String?> claimHop() async {
    final String? link = await _secureBox.read(key: _kPendingHop);
    if (link != null) await _secureBox.delete(key: _kPendingHop);
    return link;
  }

  static int _nowSec() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
