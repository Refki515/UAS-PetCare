import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/care_guide.dart';
import '../viewmodel/guide_viewmodel.dart';
import 'widgets.dart';
import 'guide_editor.dart';
import 'pet_photo_gallery_page.dart';
import 'wikimedia_pet_photo.dart';

class GuideListPage extends StatefulWidget {
  const GuideListPage({
    super.key,
    required this.viewModel,
    required this.onGuideSelected,
    this.onBack,
    this.isAdmin = false,
  });
  final GuideViewModel viewModel;
  final ValueChanged<CareGuide> onGuideSelected;
  final VoidCallback? onBack;
  final bool isAdmin;
  @override
  State<GuideListPage> createState() => _GuideListPageState();
}

class _GuideListPageState extends State<GuideListPage> {
  late final TextEditingController _searchController;
  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.viewModel.query);
  }

  @override
  void didUpdateWidget(covariant GuideListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_searchController.text != widget.viewModel.query) {
      _searchController.value = TextEditingValue(
        text: widget.viewModel.query,
        selection: TextSelection.collapsed(
          offset: widget.viewModel.query.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filtered = widget.viewModel.filteredGuides;
    return RefreshIndicator(
      onRefresh: widget.viewModel.loadGuides,
      child: CustomScrollView(
        key: const PageStorageKey('guide-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    if (widget.onBack != null) ...[
                      IconButton(
                        tooltip: 'Kembali ke Beranda',
                        onPressed: widget.onBack,
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        'Panduan',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    if (widget.isAdmin)
                      TextButton.icon(
                        key: const Key('admin-add-guide'),
                        onPressed: () =>
                            openGuideEditor(context, widget.viewModel),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Tambah'),
                      ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PetPhotoGalleryPage(
                          initialPet: widget.viewModel.petType,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.photo_library_outlined, size: 19),
                    label: const Text('Galeri Foto Hewan'),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('guide-search'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: widget.viewModel.setQuery,
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  decoration: InputDecoration(
                    hintText: 'Cari panduan perawatan',
                    prefixIcon: const Icon(Icons.search, size: 21),
                    suffixIcon: widget.viewModel.query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () => widget.viewModel.setQuery(''),
                            icon: const Icon(Icons.close, size: 19),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Kelompok hewan', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        avatar: Icon(
                          widget.viewModel.showFavoritesOnly
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_outline_rounded,
                          size: 16,
                          color: widget.viewModel.showFavoritesOnly
                              ? colors.onPrimary
                              : colors.primary,
                        ),
                        label: Text(
                          'Favorit (${widget.viewModel.bookmarkCount})',
                        ),
                        selected: widget.viewModel.showFavoritesOnly,
                        selectedColor: colors.primary,
                        labelStyle: TextStyle(
                          color: widget.viewModel.showFavoritesOnly
                              ? colors.onPrimary
                              : colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (selected) {
                          widget.viewModel.setShowFavoritesOnly(selected);
                        },
                      ),
                      const SizedBox(width: 8),
                      for (final group in [
                        'Semua',
                        ...widget.viewModel.availablePetGroups.keys,
                      ]) ...[
                        ChoiceChip(
                          label: Text(group),
                          selected:
                              !widget.viewModel.showFavoritesOnly &&
                              widget.viewModel.petGroup == group,
                          onSelected: (_) {
                            if (widget.viewModel.showFavoritesOnly) {
                              widget.viewModel.setShowFavoritesOnly(false);
                            }
                            widget.viewModel.setPetGroup(group);
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Jenis hewan (${widget.viewModel.availablePets.length})',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final pet in [
                        'Semua',
                        ...widget.viewModel.availablePets,
                      ]) ...[
                        ChoiceChip(
                          label: Text(pet),
                          selected: widget.viewModel.petType == pet,
                          onSelected: (_) => widget.viewModel.setPetType(pet),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('Topik perawatan', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final category
                          in widget.viewModel.availableCategories) ...[
                        ChoiceChip(
                          label: Text(category),
                          selected: widget.viewModel.category == category,
                          onSelected: (_) =>
                              widget.viewModel.setCategory(category),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          '${widget.viewModel.petType == 'Semua' ? 'Semua hewan' : widget.viewModel.petType} · ${filtered.length} panduan',
                          key: const Key('guide-count'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.viewModel.resetFilters,
                      child: const Text('Atur ulang'),
                    ),
                  ],
                ),
                const Divider(),
              ],
            ),
          ),
          if (filtered.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    Icon(
                      widget.viewModel.showFavoritesOnly
                          ? Icons.bookmark_border_rounded
                          : Icons.search_off,
                      size: 38,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.viewModel.showFavoritesOnly
                          ? 'Belum ada panduan favorit'
                          : 'Panduan tidak ditemukan',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.viewModel.showFavoritesOnly
                          ? 'Ketuk ikon bookmark (🔖) pada panduan untuk menyimpannya di sini.'
                          : 'Coba kata kunci lain atau atur ulang filter.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: widget.viewModel.resetFilters,
                      child: const Text('Tampilkan semua panduan'),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final guide = filtered[index];
                  return GuideCard(
                    key: ValueKey(guide.id),
                    guide: guide,
                    isBookmarked: widget.viewModel.isBookmarked(guide.id),
                    onToggleBookmark: () =>
                        widget.viewModel.toggleBookmark(guide.id),
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      widget.onGuideSelected(guide);
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class GuideDetailPage extends StatelessWidget {
  const GuideDetailPage({
    super.key,
    required this.guide,
    this.isBookmarked = false,
    this.onToggleBookmark,
    this.onDelete,
    this.onEdit,
  });
  final CareGuide guide;
  final bool isBookmarked;
  final VoidCallback? onToggleBookmark;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  static const _shareChannel = MethodChannel('petcare/share');

  Future<void> _share(BuildContext context) async {
    try {
      await _shareChannel.invokeMethod<void>('shareText', {
        'subject': guide.title,
        'text': '${guide.title}\n\n${guide.summary}',
      });
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menu berbagi belum bisa dibuka. Coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                if (onEdit != null || onDelete != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (onEdit != null)
                        TextButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit'),
                        ),
                      if (onDelete != null)
                        TextButton.icon(
                          onPressed: onDelete,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Hapus'),
                        ),
                    ],
                  ),
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(20),
                      ),
                      child: AspectRatio(
                        aspectRatio: 1.07,
                        child: WikimediaPetPhoto(petType: guide.petType),
                      ),
                    ),
                    Positioned(
                      top: 14,
                      left: 16,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        child: BackButton(
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ),
                    if (onToggleBookmark != null)
                      Positioned(
                        top: 14,
                        left: 70,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: IconButton(
                            icon: Icon(
                              isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_outline_rounded,
                              color: isBookmarked
                                  ? colors.primary
                                  : colors.onSurface,
                              size: 20,
                            ),
                            tooltip: isBookmarked
                                ? 'Hapus dari favorit'
                                : 'Simpan ke favorit',
                            onPressed: onToggleBookmark,
                          ),
                        ),
                      ),
                    if (!kIsWeb &&
                        defaultTargetPlatform == TargetPlatform.android)
                      Positioned(
                        top: 14,
                        right: 16,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          child: IconButton(
                            key: const Key('share-guide'),
                            icon: const Icon(Icons.share_outlined, size: 20),
                            tooltip: 'Bagikan panduan',
                            onPressed: () => _share(context),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 14,
                      right: 18,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.schedule, size: 14),
                            const SizedBox(width: 5),
                            Text(
                              '${guide.readingMinutes} menit baca',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 7,
                        children: [
                          for (final label in [
                            guide.petGroup,
                            guide.petType,
                            guide.category,
                          ])
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onPrimaryContainer,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(guide.title, style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 10),
                      Text(
                        guide.summary,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Yang disiapkan',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 15),
                            for (
                              var i = 0;
                              i < guide.materials.length;
                              i++
                            ) ...[
                              if (i > 0) const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 18,
                                    color: colors.onPrimaryContainer,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      guide.materials[i],
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        'Langkah perawatan',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 17),
                      for (var i = 0; i < guide.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 19),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: colors.primaryContainer,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  guide.steps[i],
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer.withValues(
                            alpha: 0.65,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 17,
                                  color: colors.onPrimaryContainer,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Catatan',
                                  style: theme.textTheme.titleSmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Text(guide.note, style: theme.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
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
