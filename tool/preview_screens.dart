// ignore_for_file: avoid_print
import 'dart:io';
import 'package:image/image.dart' as img;

// ──────────────────────────────────────────────────────────────────────────────
// Button rendering helpers (mirrors slide_button.dart visuals)
// ──────────────────────────────────────────────────────────────────────────────

/// Draws a pill button (yellow-gradient). Returns a new image.
img.Image _drawPill(int w, int h, String label) {
  final canvas = img.Image(width: w, height: h);
  // gradient background yellow → orange
  for (int y = 0; y < h; y++) {
    final t = y / h;
    final r = (255 * (1 - t * 0.3)).round().clamp(0, 255);
    final g = (224 * (1 - t * 0.35)).round().clamp(0, 255);
    final b = (0 + 48 * t).round().clamp(0, 255);
    for (int x = 0; x < w; x++) {
      if (_inRoundRect(x, y, w, h, 18)) {
        canvas.setPixelRgba(x, y, r, g, b, 255);
      }
    }
  }
  // white border
  _strokeRoundRect(canvas, w, h, 18, img.ColorRgba8(255, 255, 255, 255), 3);
  img.drawString(canvas, label,
      font: img.arial48,
      x: w ~/ 2 - label.length * 14,
      y: h ~/ 2 - 20,
      color: img.ColorRgba8(255, 255, 255, 255));
  return canvas;
}

/// Draws a ghost button (dark semi-transparent).
img.Image _drawGhost(int w, int h, String label) {
  final canvas = img.Image(width: w, height: h);
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      if (_inRoundRect(x, y, w, h, 18)) {
        canvas.setPixelRgba(x, y, 0, 0, 0, 140);
      }
    }
  }
  _strokeRoundRect(canvas, w, h, 18, img.ColorRgba8(255, 255, 255, 190), 2);
  img.drawString(canvas, label,
      font: img.arial48,
      x: w ~/ 2 - label.length * 14,
      y: h ~/ 2 - 20,
      color: img.ColorRgba8(255, 255, 255, 255));
  return canvas;
}

bool _inRoundRect(int x, int y, int w, int h, int r) {
  if (x < r && y < r) return _dist(x, y, r, r) <= r;
  if (x >= w - r && y < r) return _dist(x, y, w - r - 1, r) <= r;
  if (x < r && y >= h - r) return _dist(x, y, r, h - r - 1) <= r;
  if (x >= w - r && y >= h - r) return _dist(x, y, w - r - 1, h - r - 1) <= r;
  return x >= 0 && x < w && y >= 0 && y < h;
}

double _dist(int x, int y, int cx, int cy) {
  final dx = x - cx;
  final dy = y - cy;
  return (dx * dx + dy * dy).toDouble();
}

void _strokeRoundRect(img.Image c, int w, int h, int r, img.Color color, int t) {
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      if (_inRoundRect(x, y, w, h, r) && !_inRoundRect(x, y, w, h, r - t + 1)) {
        c.setPixelRgba(x, y, color.r.toInt(), color.g.toInt(), color.b.toInt(), color.a.toInt());
      }
    }
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Composite: draw btn(s) on top of background
// ──────────────────────────────────────────────────────────────────────────────

img.Image _composite(img.Image bg, List<({int x, int y, img.Image btn})> items) {
  for (final item in items) {
    img.compositeImage(bg, item.btn, dstX: item.x, dstY: item.y);
  }
  return bg;
}

img.Image _loadWebp(String path) {
  final bytes = File(path).readAsBytesSync();
  return img.decodeImage(bytes)!;
}

img.Image _scale(img.Image src, double factor) =>
    img.copyResize(src, width: (src.width * factor).round());

void main() {
  final outDir = Directory('build/screen_previews')..createSync(recursive: true);

  // ── NoWifi portrait ──────────────────────────────────────────────────────────
  {
    const W = 1080, H = 2400;
    // btn: 60% width, centered, bottom 8%
    final bw = (W * 0.60).round(), bh = 100;
    final bx = (W - bw) ~/ 2;
    final by = H - (H * 0.08).round() - bh;
    final bg = _loadWebp('assets/Vertical_Nowifi_Screen.webp');
    final btn = _drawPill(bw, bh, 'RETRY');
    final out = _composite(bg, [(x: bx, y: by, btn: btn)]);
    File('${outDir.path}/nowifi_portrait.png')
        .writeAsBytesSync(img.encodePng(_scale(out, 0.4)));
    print('nowifi_portrait done');
  }

  // ── NoWifi landscape ─────────────────────────────────────────────────────────
  {
    const W = 2400, H = 1080;
    final bw = (W * 0.30).round(), bh = 90;
    final bx = (W - bw) ~/ 2;
    final by = H - (H * 0.08).round() - bh;
    final bg = _loadWebp('assets/Horizontal_Nowifi_Screen.webp');
    final btn = _drawPill(bw, bh, 'RETRY');
    final out = _composite(bg, [(x: bx, y: by, btn: btn)]);
    File('${outDir.path}/nowifi_landscape.png')
        .writeAsBytesSync(img.encodePng(_scale(out, 0.4)));
    print('nowifi_landscape done');
  }

  // ── Bell portrait ────────────────────────────────────────────────────────────
  {
    const W = 1080, H = 2400;
    final bw = (W * 0.62).round(), bh = 100;
    final bx = (W - bw) ~/ 2;
    final byAccept = H - (H * 0.08).round() - bh * 2 - 26;
    final bySkip   = byAccept + bh + 26;
    final bg = _loadWebp('assets/Vertical_Notifications_Screen.webp');
    final accept = _drawPill(bw, bh, 'ACCEPT');
    final skip   = _drawGhost(bw, bh, 'SKIP');
    final out = _composite(bg, [
      (x: bx, y: byAccept, btn: accept),
      (x: bx, y: bySkip,   btn: skip),
    ]);
    File('${outDir.path}/bell_portrait.png')
        .writeAsBytesSync(img.encodePng(_scale(out, 0.4)));
    print('bell_portrait done');
  }

  // ── Bell landscape ───────────────────────────────────────────────────────────
  // Skip LEFT, Accept RIGHT, same width, in a row.
  {
    const W = 2400, H = 1080;
    final bw = (W * 0.28).round(), bh = 88;
    const gap = 40;
    final rowW = bw * 2 + gap;
    final rowX = (W - rowW) ~/ 2;
    final by   = H - (H * 0.08).round() - bh;
    final bg = _loadWebp('assets/Horizontal_Notifications_Screen.webp');
    final skip   = _drawGhost(bw, bh, 'SKIP');
    final accept = _drawPill(bw, bh, 'ACCEPT');
    final out = _composite(bg, [
      (x: rowX,            y: by, btn: accept),
      (x: rowX + bw + gap, y: by, btn: skip),
    ]);
    File('${outDir.path}/bell_landscape.png')
        .writeAsBytesSync(img.encodePng(_scale(out, 0.4)));
    print('bell_landscape done');
  }
}
