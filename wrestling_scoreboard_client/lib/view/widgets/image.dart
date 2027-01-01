import 'dart:typed_data';

import 'package:file_selector/file_selector.dart' as file_selector;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg_provider/flutter_svg_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/provider/local_preferences_provider.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/utils/image.dart';
import 'package:wrestling_scoreboard_client/view/widgets/dialogs.dart';
import 'package:wrestling_scoreboard_client/view/widgets/form.dart';

ImageProvider _getImageProviderFromString(String imageUri) {
  return imageUri.toLowerCase().endsWith('.svg') ? Svg(imageUri, source: SvgSource.network) : NetworkImage(imageUri);
}

/// Provides the image of the [imageUri], which is either an external URL or the path of an uploaded image.
class ImageUriBuilder extends ConsumerWidget {
  final String imageUri;

  /// The image is `null`, as long as the URL of the server is loading.
  final Widget Function(BuildContext context, ImageProvider? image) builder;

  const ImageUriBuilder({super.key, required this.imageUri, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isUploadedImage(imageUri)) return builder(context, _getImageProviderFromString(imageUri));
    return FutureBuilder<String>(
      future: ref.watch(apiUrlProvider),
      builder: (context, snapshot) => builder(
        context,
        snapshot.hasData ? _getImageProviderFromString(resolveImageUri(imageUri, apiUrl: snapshot.data!)) : null,
      ),
    );
  }
}

class CircularImage extends StatelessWidget {
  final String imageUri;
  final double size;
  final double? borderWidth;
  final Color? borderColor;

  const CircularImage({super.key, required this.imageUri, this.size = 24, this.borderWidth, this.borderColor});

  @override
  Widget build(BuildContext context) {
    return ImageUriBuilder(
      imageUri: imageUri,
      builder: (context, image) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          image: image == null
              ? null
              : DecorationImage(image: image, fit: BoxFit.cover, alignment: Alignment.topCenter),
          borderRadius: BorderRadius.all(Radius.circular(size / 2)),
          border: borderWidth == null ? null : Border.all(color: borderColor ?? Colors.white, width: borderWidth!),
        ),
      ),
    );
  }
}

/// Selects an image by entering its URL or by uploading a file.
class ImageInput extends ConsumerStatefulWidget {
  final String? initialValue;
  final FormFieldSetter<String> onSaved;

  const ImageInput({super.key, required this.initialValue, required this.onSaved});

  @override
  ConsumerState<ImageInput> createState() => _ImageInputState();
}

class _ImageInputState extends ConsumerState<ImageInput> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _upload() async {
    final localizations = context.l10n;
    final file = await file_selector.openFile(
      acceptedTypeGroups: [
        file_selector.XTypeGroup(
          label: localizations.image,
          extensions: const ['jpg', 'jpeg', 'png', 'webp', 'svg'],
          mimeTypes: const ['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml'],
          uniformTypeIdentifiers: const ['public.jpeg', 'public.png', 'org.webmproject.webp', 'public.svg-image'],
        ),
      ],
    );
    if (file == null || !mounted) return;

    Uint8List? data;
    String? imageUri;
    final isCompleted = await showLoadingDialog(
      context: context,
      showSuccess: false,
      runAsync: () async {
        data = await prepareImageForUpload(await file.readAsBytes(), fileName: file.name);
        if (data == null) return;
        imageUri = await (await ref.read(dataManagerProvider)).uploadImage(data!, fileName: file.name);
      },
    );
    if (!isCompleted || !mounted) return;
    if (data == null) {
      await showOkDialog(context: context, child: Text(localizations.unsupportedImageFormat));
    } else {
      _controller.text = imageUri!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = context.l10n;
    return ListTile(
      leading: ValueListenableBuilder(
        valueListenable: _controller,
        builder: (context, value, child) =>
            value.text.isEmpty ? const Icon(Icons.image) : CircularImage(imageUri: value.text),
      ),
      title: TextFormField(
        controller: _controller,
        keyboardType: TextInputType.url,
        // Convert empty value to null
        onSaved: (value) => widget.onSaved((value?.isEmpty ?? true) ? null : value),
        decoration: CustomInputDecoration(isMandatory: false, label: localizations.image, localizations: localizations),
      ),
      trailing: IconButton(icon: const Icon(Icons.upload), tooltip: localizations.uploadImage, onPressed: _upload),
    );
  }
}
