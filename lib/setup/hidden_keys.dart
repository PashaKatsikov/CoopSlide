import '../mask/shroud.dart';

// Sensitive endpoints and credentials, keystream-encoded so they do not
// appear as plaintext strings in the compiled APK. Populated by
// `dart run tool/pack_secrets.dart`.

// gateEndpoint  <= "https://coopslide.com/config.php"
const List<int> _gateEndpoint = <int>[
  63, 128, 209, 228, 93, 212, 178, 43, 214, 109, 246, 241, 124, 140,
  41, 146, 66, 70, 72, 194, 4, 128, 103, 191, 238, 204, 98, 161, 37,
  3, 33, 154,
];

// gcdBase  <= "https://gcdsdk.appsflyer.com/install_data/v4.0/"
const List<int> _gcdBase = <int>[
  63, 128, 209, 228, 93, 212, 178, 43, 210, 97, 253, 242, 107, 139,
  110, 151, 87, 24, 88, 203, 5, 214, 97, 162, 174, 201, 100, 171, 36,
  26, 39, 153, 243, 215, 100, 164, 224, 66, 250, 88, 218, 140, 95,
  242, 76, 228, 54,
];

// chromeVersion  <= "149.0.7734.183"
const List<int> _chromeTag = <int>[
  102, 192, 156, 186, 30, 192, 170, 51, 134, 54, 183, 176, 55, 211,
];

// webkitVersion  <= "537.36"
const List<int> _webkitTag = <int>[
  98, 199, 146, 186, 29, 216,
];

// AppsFlyer dev key.
const List<int> _afKey = <int>[
  38, 150, 144, 222, 72, 162, 211, 67, 218, 67, 234, 219, 98, 185, 51,
  195, 86, 80, 113, 216, 42, 231,
];

// Firebase project number.
const List<int> _fbProject = <int>[
  100, 194, 150, 162, 31, 223, 168, 61, 140, 54, 169, 184,
];

String peekGateUrl() => unwrap(_gateEndpoint);
String peekAfKey() => unwrap(_afKey);
String peekFbProject() => unwrap(_fbProject);
String peekChromeTag() => unwrap(_chromeTag);
String peekWebkitTag() => unwrap(_webkitTag);

String peekGcdUrl(String appId, String deviceId) {
  final String base = unwrap(_gcdBase);
  if (base.isEmpty) return '';
  return '$base$appId?devkey=${peekAfKey()}&device_id=$deviceId';
}
