import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:wrestling_scoreboard_client/services/network/remote/url.dart';

/// The maximum width and height of uploaded images in pixels.
const maxImageDimension = 512;

/// Resolves the path of an uploaded image against the [apiUrl], whereas external URLs are not changed.
///
/// So the images are still available, if the domain of the server changes.
String resolveImageUri(String imageUri, {required String apiUrl}) =>
    isUploadedImage(imageUri) ? '${adaptLocalhost(apiUrl)}$imageUri' : imageUri;

/// Whether the image is located on the server. Its URI is a path relative to the API.
bool isUploadedImage(String imageUri) => imageUri.startsWith('/') && !imageUri.startsWith('//');

/// Shrinks the image to [maxImageDimension], which also removes its metadata, e.g. the location of a photo.
///
/// Smaller images and SVGs are not changed, as converting them, e.g. from WebP to PNG, would only enlarge the file.
/// Returns `null`, if the format is not supported.
Future<Uint8List?> prepareImageForUpload(Uint8List data, {required String fileName}) async {
  if (fileName.toLowerCase().endsWith('.svg')) return data;

  final ui.Codec codec;
  final ui.Image image;
  var isSmall = false;
  try {
    codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(data),
      getTargetSize: (width, height) {
        isSmall = width <= maxImageDimension && height <= maxImageDimension;
        if (isSmall) return const ui.TargetImageSize();
        // The other dimension is scaled proportionally.
        return width >= height
            ? const ui.TargetImageSize(width: maxImageDimension)
            : const ui.TargetImageSize(height: maxImageDimension);
      },
    );
    image = (await codec.getNextFrame()).image;
  } catch (_) {
    // The exceptions on unsupported or corrupt images differ between the platforms.
    return null;
  }
  try {
    if (isSmall) return data;
    // PNG is the only compressed format, which Flutter can encode.
    // TODO: Use WebP to reduce the file size, if Flutter supports encoding it: https://github.com/flutter/flutter/issues/16635
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png?.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } finally {
    image.dispose();
    codec.dispose();
  }
}
