import 'package:flutter/material.dart';

import '../data/pet_photo_repository.dart';
import 'wikimedia_pet_photo.dart';

class PetPhotoGalleryPage extends StatefulWidget {
  const PetPhotoGalleryPage({
    super.key,
    this.initialPet,
    this.repository = const PetPhotoRepository(),
  });

  final String? initialPet;
  final PetPhotoRepository repository;

  @override
  State<PetPhotoGalleryPage> createState() => _PetPhotoGalleryPageState();
}

class _PetPhotoGalleryPageState extends State<PetPhotoGalleryPage> {
  late String _pet =
      PetPhotoRepository.categories.containsKey(widget.initialPet)
      ? widget.initialPet!
      : PetPhotoRepository.categories.keys.first;
  final _requests = <String, Future<List<PetPhoto>>>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Galeri Foto Hewan')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wikimedia Commons',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      DropdownButton<String>(
                        isExpanded: true,
                        value: _pet,
                        items: [
                          for (final pet in PetPhotoRepository.categories.keys)
                            DropdownMenuItem(value: pet, child: Text(pet)),
                        ],
                        onChanged: (pet) {
                          if (pet != null) setState(() => _pet = pet);
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: FutureBuilder<List<PetPhoto>>(
                    future: _requests.putIfAbsent(
                      _pet,
                      () => widget.repository.load(_pet),
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError ||
                          snapshot.data?.isEmpty != false) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                snapshot.hasError
                                    ? 'Foto belum bisa dimuat.'
                                    : 'Belum ada foto untuk kategori ini.',
                              ),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _requests.remove(_pet)),
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        );
                      }
                      final photos = snapshot.data!;
                      return ListView.separated(
                        key: ValueKey(_pet),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: photos.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final photo = photos[index];
                          return Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: colors.outlineVariant),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AspectRatio(
                                  aspectRatio: 16 / 10,
                                  child: ColoredBox(
                                    color: colors.primaryContainer,
                                    child: Image.network(
                                      photo.thumbnail.toString(),
                                      headers: wikimediaPhotoHeaders,
                                      semanticLabel: photo.title,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Text(
                                          'Foto tidak dapat ditampilkan',
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                ListTile(
                                  title: Text(photo.title),
                                  subtitle: Text(
                                    [
                                      if (photo.artist.isNotEmpty) photo.artist,
                                      photo.license,
                                    ].join(' · '),
                                  ),
                                  trailing: IconButton(
                                    tooltip: 'Buka sumber dan lisensi',
                                    onPressed: () => showWikimediaPhotoCredit(
                                      context,
                                      photo,
                                    ),
                                    icon: const Icon(
                                      Icons.open_in_new,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
