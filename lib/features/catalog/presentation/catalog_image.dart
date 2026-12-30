import 'package:flutter/material.dart';

import '../domain/catalog_models.dart';

/// Bound native image decoding to the physical size used by the UI, and
/// request a responsive WebP derivative when the API advertises one.
class CatalogImage extends StatelessWidget {
  const CatalogImage({
    required this.media,
    required this.height,
    this.width,
    super.key,
  });
  final CatalogMedia media;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final logicalWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          final requested =
              (logicalWidth * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(1, 1440)
                  .toInt();
          final pixels = media.width != null && media.width! > 0
              ? requested.clamp(1, media.width!).toInt()
              : requested;
          final selected = media.urlForWidth(pixels);
          Widget placeholder() =>
              const Center(child: Icon(Icons.broken_image_outlined));
          Widget load(String url, {required bool fallback}) => Image.network(
            url,
            width: logicalWidth,
            height: height,
            fit: BoxFit.cover,
            cacheWidth: pixels,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, _, _) =>
                fallback && media.url.isNotEmpty && url != media.url
                ? load(media.url, fallback: false)
                : placeholder(),
          );
          if (selected.isEmpty) return placeholder();
          return load(selected, fallback: true);
        },
      ),
    );
  }
}
