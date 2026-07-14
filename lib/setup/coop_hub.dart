import 'hidden_keys.dart';
import 'public_links.dart';

/// Single access point for app-wide constants. Identity fields are
/// plain; endpoints/credentials resolve lazily through the shroud so
/// plaintext never lands in the binary.
class CoopHub {
  CoopHub._();

  static const String packageId = 'com.coopslide.coopslide';
  static const String marketId = 'com.coopslide.coopslide';
  static const String displayName = 'Coop Slide';

  // Numeric App Store id — Android build only, keep empty.
  static const String appStoreNumericId = '';

  static String get gateUrl => peekGateUrl();
  static String get attributionKey => peekAfKey();
  static String get messagingProject => peekFbProject();

  static const String privacyUrl = kPrivacyLink;
  static const String helpUrl = kSupportLink;
  static const String homeUrl = kSiteHome;

  /// Re-offer the push invite this many seconds after a Skip (3 days).
  static const int pushInviteCooldownSeconds = 3 * 24 * 60 * 60;

  /// Retry attribution via GCD when the first callback reports Organic.
  static const int organicRecheckSeconds = 5;
}
