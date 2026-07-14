import 'dart:typed_data';

// Keystream string hider used to keep sensitive URLs and keys out of the
// APK's static string table. Sensitive strings ship as encoded byte
// lists, never as plaintext literals.
//
// Scheme:
//   1. FNV-1a 32-bit hash over the seed bytes.
//   2. Xorshift32 seeded by the hash produces a length-N keystream.
//   3. Each output byte = input ^ stream[i % N] ^ (i & 0xFF).
//
// The transform is symmetric — the same routine encodes (see
// `tool/pack_secrets.dart`) and decodes (here).

const String _saltPhrase = 'Cs!7wPq3nkV';
const int _tapeLen = 30;

Uint8List _buildTape() {
  int hash = 0x811C9DC5;
  for (final int c in _saltPhrase.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x9E3779B9 : hash;
  final Uint8List tape = Uint8List(_tapeLen);
  for (int i = 0; i < _tapeLen; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    tape[i] = (state >> 16) & 0xFF;
  }
  return tape;
}

final Uint8List _tape = _buildTape();

/// Decodes an encoded byte list back into the original string.
/// Empty input returns "" — safe path when a secret is not yet packed.
String unwrap(List<int> packed) {
  if (packed.isEmpty) return '';
  final Uint8List out = Uint8List(packed.length);
  for (int i = 0; i < packed.length; i++) {
    out[i] = (packed[i] ^ _tape[i % _tapeLen] ^ (i & 0xFF)) & 0xFF;
  }
  return String.fromCharCodes(out);
}
