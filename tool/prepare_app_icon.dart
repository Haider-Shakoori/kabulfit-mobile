import 'dart:io';

import 'package:image/image.dart' as img;

/// Builds a non-transparent, square launcher master from KabulFit's original
/// wordmark logo used by the legacy TestFlight build.
Future<void> main() async {
  final source = File('assets/brand/kabulfit-original-logo.png');
  if (!source.existsSync()) {
    throw StateError('Missing KabulFit original logo: ${source.path}');
  }
  final decoded = img.decodePng(await source.readAsBytes());
  if (decoded == null) {
    throw StateError('Unable to decode KabulFit original logo PNG');
  }
  const size = 1024;
  final canvas = img.Image(width: size, height: size, numChannels: 4);
  img.fill(canvas, color: img.ColorRgb8(255, 252, 248));
  final resized = img.copyResize(
    decoded,
    width: 742,
    interpolation: img.Interpolation.cubic,
  );
  img.compositeImage(
    canvas,
    resized,
    dstX: (size - resized.width) ~/ 2,
    dstY: (size - resized.height) ~/ 2,
  );
  const output = 'assets/brand/kabulfit-icon-square.png';
  await File(output).writeAsBytes(img.encodePng(canvas));
  stdout.writeln('Prepared original-logo 1024px launcher master: $output');
}
