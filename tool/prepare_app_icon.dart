import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Uses the exact red-background KabulFit brand icon from the repository.
Future<void> main() async {
  final source = File('assets/brand/kabulfit-original-logo.png');
  if (!source.existsSync()) {
    throw StateError('Missing KabulFit brand icon: ${source.path}');
  }
  final bytes = await source.readAsBytes();
  final decoded = img.decodePng(bytes);
  if (decoded == null || decoded.width != 1024 || decoded.height != 1024) {
    throw StateError('KabulFit brand icon must be a 1024x1024 PNG');
  }
  const output = 'assets/brand/kabulfit-icon-square.png';
  await File(output).writeAsBytes(Uint8List.fromList(bytes));
  stdout.writeln('Copied exact red-background KabulFit icon: $output');
}
