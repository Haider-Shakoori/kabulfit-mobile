import 'dart:io';

import 'package:image/image.dart' as img;

/// Uses the exact red-background KabulFit brand icon and prepares Apple's
/// required 1024x1024 marketing icon without changing its artwork.
Future<void> main() async {
  final source = File('assets/brand/kabulfit-original-logo.png');
  if (!source.existsSync()) {
    throw StateError('Missing KabulFit brand icon: ${source.path}');
  }
  final decoded = img.decodePng(await source.readAsBytes());
  if (decoded == null) {
    throw StateError('Unable to decode KabulFit brand icon PNG');
  }
  final icon = img.copyResize(
    decoded,
    width: 1024,
    height: 1024,
    interpolation: img.Interpolation.cubic,
  );
  // Apple requires the marketing icon to be fully opaque; keep the exact RGB artwork.\n  for (final pixel in icon) {\n    pixel.a = 255;\n  }\n  const output = 'assets/brand/kabulfit-icon-square.png';
  await File(output).writeAsBytes(img.encodePng(icon));
  stdout.writeln('Prepared exact KabulFit brand icon at 1024x1024: $output');
}
