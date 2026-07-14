import 'dart:convert';

import '../schema/verdict_packet.dart';
import '../setup/coop_hub.dart';
import 'slide_store.dart';
import 'sneak_client.dart';

/// Posts the attribution body, reads the verdict. On an approved reply
/// the destination + ttl are cached so returning launches can fall back
/// to it if the network later fails. A missing endpoint or any error
/// yields a failure verdict, which routes the user to the native game.
class GateWire {
  GateWire(this._store);

  final SlideStore _store;

  Future<VerdictPacket> ping(Map<String, dynamic> body) async {
    final String endpoint = CoopHub.gateUrl;
    if (endpoint.isEmpty) {
      return VerdictPacket.fail('no-endpoint');
    }

    try {
      final dynamic response = await sneakClient
          .post(
            Uri.parse(endpoint),
            headers: <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        return VerdictPacket.fail('http-${response.statusCode}');
      }

      final Map<String, dynamic> map =
          jsonDecode(response.body) as Map<String, dynamic>;
      final VerdictPacket verdict = VerdictPacket.fromMap(map);

      if (verdict.approved && verdict.hasDestination) {
        await _store.writeCachedDest(verdict.destination!);
        if (verdict.expiresAt != null) {
          await _store.writeDestTtl(verdict.expiresAt!);
        }
      }
      return verdict;
    } catch (e) {
      return VerdictPacket.fail(e.toString());
    }
  }

  Future<String?> cached() => _store.readCachedDest();
}
