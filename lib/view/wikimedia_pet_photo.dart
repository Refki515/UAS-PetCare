import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/pet_photo_repository.dart';

class WikimediaPetPhoto extends StatefulWidget {
  const WikimediaPetPhoto({
    super.key,
    required this.petType,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.showCredit = true,
    this.repository = const PetPhotoRepository(),
  });

  final String petType;
  final double? width;
  final double? height;
  final BoxFit fit;
  final bool showCredit;
  final PetPhotoRepository repository;

  @override
  State<WikimediaPetPhoto> createState() => _WikimediaPetPhotoState();
}

class _WikimediaPetPhotoState extends State<WikimediaPetPhoto> {
  late Future<List<PetPhoto>>? _photos = _load();

  Future<List<PetPhoto>>? _load() {
    final pet = widget.petType == 'Burung' ? 'Burung Kicau' : widget.petType;
    if (!PetPhotoRepository.categories.containsKey(pet)) return null;
    return widget.repository.load(pet);
  }

  @override
  void didUpdateWidget(covariant WikimediaPetPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.petType != widget.petType ||
        oldWidget.repository != widget.repository) {
      _photos = _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.primaryContainer,
      child: Center(
        child: Icon(
          Icons.pets_outlined,
          color: colors.onPrimaryContainer,
          size: widget.width != null && widget.width! < 100 ? 18 : 40,
        ),
      ),
    );
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: FutureBuilder<List<PetPhoto>>(
        future: _photos,
        builder: (context, snapshot) {
          final photos = snapshot.data;
          if (snapshot.connectionState != ConnectionState.done ||
              photos == null ||
              photos.isEmpty) {
            return placeholder;
          }
          final photo = photos.first;
          return Image.network(
            photo.thumbnail.toString(),
            headers: wikimediaPhotoHeaders,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            semanticLabel: widget.petType,
            errorBuilder: (_, _, _) => placeholder,
            frameBuilder: (context, child, frame, _) {
              if (frame == null) return placeholder;
              if (!widget.showCredit) {
                return GestureDetector(
                  onLongPress: () => showWikimediaPhotoCredit(
                    context,
                    photo,
                    cropped: widget.fit == BoxFit.cover,
                  ),
                  child: child,
                );
              }
              return Stack(
                fit: StackFit.expand,
                children: [
                  child,
                  Positioned(
                    bottom: 2,
                    left: 2,
                    child: Material(
                      color: Colors.white.withValues(alpha: .92),
                      shape: const CircleBorder(),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        iconSize: 16,
                        tooltip: 'Kredit foto ${widget.petType}',
                        onPressed: () => showWikimediaPhotoCredit(
                          context,
                          photo,
                          cropped: widget.fit == BoxFit.cover,
                        ),
                        icon: const Icon(Icons.info_outline),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

Map<String, String>? get wikimediaPhotoHeaders =>
    kIsWeb ? null : const {'User-Agent': PetPhotoRepository.userAgent};

Future<void> showWikimediaPhotoCredit(
  BuildContext context,
  PetPhoto photo, {
  bool cropped = false,
}) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    scrollable: true,
    title: const Text('Kredit foto'),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(photo.title),
        if (photo.artist.isNotEmpty) Text(photo.artist),
        Text(photo.license),
        if (cropped) const Text('Foto dapat terpotong mengikuti bingkai.'),
        const SizedBox(height: 8),
        SelectableText(photo.source.toString()),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
      TextButton(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: photo.source.toString()));
          if (context.mounted) Navigator.pop(context);
        },
        child: const Text('Salin tautan'),
      ),
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        TextButton(
          onPressed: () async {
            try {
              await const MethodChannel(
                'petcare/links',
              ).invokeMethod<void>('openUrl', photo.source.toString());
            } on PlatformException {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Browser tidak tersedia.')),
                );
              }
            } on MissingPluginException {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Gunakan Salin tautan.')),
                );
              }
            }
          },
          child: const Text('Buka sumber'),
        ),
    ],
  ),
);
