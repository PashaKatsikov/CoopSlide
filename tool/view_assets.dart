// ignore_for_file: avoid_print
import 'dart:io';
import 'package:image/image.dart' as img;

img.Image _openAny(String path) {
  final bytes = File(path).readAsBytesSync();
  return img.decodeImage(bytes)!;
}

img.Image _cover(img.Image src, int w, int h) {
  final sr = src.width / src.height, tr = w / h;
  int cw = src.width, ch = src.height, cx = 0, cy = 0;
  if (sr > tr) { cw = (src.height * tr).round(); cx = (src.width - cw) ~/ 2; }
  else { ch = (src.width / tr).round(); cy = (src.height - ch) ~/ 2; }
  return img.copyResize(img.copyCrop(src, x: cx, y: cy, width: cw, height: ch), width: w, height: h);
}

void main() {
  final out = Directory('build/screen_previews')..createSync(recursive: true);

  // Just render the raw asset screens to PNG so we can read them.
  for (final name in [
    'Vertical_Nowifi_Screen',
    'Horizontal_Nowifi_Screen',
    'Vertical_Notifications_Screen',
    'Horizontal_Notifications_Screen',
  ]) {
    final img.Image raw = _openAny('assets/$name.webp');
    final scaled = img.copyResize(raw, width: (raw.width * 0.4).round());
    File('${out.path}/${name}.png').writeAsBytesSync(img.encodePng(scaled));
    print('$name  ${raw.width}x${raw.height}');
  }
}
