/// Parsed reply from the gate endpoint.
///
/// Wire format from the backend is `{ ok, url, expires, message }`; the
/// Dart-side fields are renamed but the JSON keys are mapped verbatim so
/// the backend contract is preserved.
class VerdictPacket {
  const VerdictPacket({
    required this.approved,
    this.destination,
    this.note,
    this.expiresAt,
  });

  final bool approved;
  final String? destination;
  final String? note;
  final int? expiresAt;

  factory VerdictPacket.fromMap(Map<String, dynamic> map) => VerdictPacket(
        approved: map['ok'] as bool? ?? false,
        destination: map['url'] as String?,
        note: map['message'] as String?,
        expiresAt: map['expires'] as int?,
      );

  factory VerdictPacket.fail(String note) =>
      VerdictPacket(approved: false, note: note);

  bool get hasDestination =>
      destination != null && destination!.isNotEmpty;
}
