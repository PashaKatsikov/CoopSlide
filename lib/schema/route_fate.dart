/// Which experience the shell locked onto for this install.
///
/// - [portal]  → previously routed to the WebView (gray).
/// - [arcade]  → previously routed to the native game (white).
/// - [blank]   → first launch, not yet decided.
enum RouteFate {
  portal,
  arcade,
  blank;

  static RouteFate parse(String? raw) {
    switch (raw) {
      case 'portal':
        return RouteFate.portal;
      case 'arcade':
        return RouteFate.arcade;
      default:
        return RouteFate.blank;
    }
  }

  String stamp() => name;
}
