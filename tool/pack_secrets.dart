// ignore_for_file: avoid_print
// Encodes plaintext secrets into byte arrays for lib/setup/hidden_keys.dart.
// Mirrors lib/mask/shroud.dart exactly.
//
// Usage:  dart run tool/pack_secrets.dart
// Keep the salt and tape length identical to shroud.dart.

const String saltPhrase = 'Cs!7wPq3nkV';
const int tapeLen = 30;

List<int> buildTape() {
  int hash = 0x811C9DC5;
  for (final int c in saltPhrase.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x9E3779B9 : hash;
  final List<int> tape = List<int>.filled(tapeLen, 0);
  for (int i = 0; i < tapeLen; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    tape[i] = (state >> 16) & 0xFF;
  }
  return tape;
}

final List<int> tape = buildTape();

List<int> pack(String plain) {
  final List<int> bytes = plain.codeUnits;
  final List<int> out = List<int>.filled(bytes.length, 0);
  for (int i = 0; i < bytes.length; i++) {
    out[i] = (bytes[i] ^ tape[i % tapeLen] ^ (i & 0xFF)) & 0xFF;
  }
  return out;
}

void emit(String label, String plain) {
  if (plain.isEmpty) {
    print('// $label — (empty)');
    print('const <int>[];\n');
    return;
  }
  print('// $label  <= "$plain"');
  print('const <int>[${pack(plain).join(', ')}],\n');
}

void main() {
  const String gateEndpoint = 'https://coopslide.com/config.php';
  const String gcdBase = 'https://gcdsdk.appsflyer.com/install_data/v4.0/';
  // Unique per project — never reuse a build/patch pair across apps.
  const String chromeVersion = '149.0.7734.183';
  const String webkitVersion = '537.36';
  const String attributionKey = 'qb5JfLNGoAsZmYs5q8ZuCH';
  const String messagingProject = '363611599409';

  print('=== Coop Slide secret packer ===\n');
  emit('gateEndpoint', gateEndpoint);
  emit('gcdBase', gcdBase);
  emit('chromeVersion', chromeVersion);
  emit('webkitVersion', webkitVersion);
  emit('attributionKey', attributionKey);
  emit('messagingProject', messagingProject);
}
