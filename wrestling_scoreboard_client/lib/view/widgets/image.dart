import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg_provider/flutter_svg_provider.dart';

ImageProvider getImageProviderFromString(String imageUri) {
  return imageUri.toLowerCase().endsWith('.svg') ? Svg(imageUri, source: SvgSource.network) : NetworkImage(imageUri);
}

class CircularImage extends StatelessWidget {
  final ImageProvider imageProvider;
  final double size;
  final double? borderWidth;
  final Color? borderColor;

  CircularImage({super.key, required String imageUri, this.size = 24, this.borderWidth, this.borderColor})
    : imageProvider = getImageProviderFromString(imageUri);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        image: DecorationImage(image: imageProvider, fit: BoxFit.cover, alignment: Alignment.topCenter),
        borderRadius: BorderRadius.all(Radius.circular(size / 2)),
        border: borderWidth == null ? null : Border.all(color: borderColor ?? Colors.white, width: borderWidth!),
      ),
    );
  }
}
