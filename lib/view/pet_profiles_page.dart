import 'package:flutter/material.dart';

import '../model/pet_profile.dart';
import '../viewmodel/pet_profile_viewmodel.dart';
import '../viewmodel/schedule_viewmodel.dart';
import 'schedule_form_page.dart';

const _catPortrait = 'assets/images/auth_kitten.webp';

class PetProfilesPage extends StatelessWidget {
  const PetProfilesPage({
    super.key,
    required this.viewModel,
    this.scheduleViewModel,
    this.imageForPet,
    required this.petGroups,
    this.onRetryCatalog,
  });

  final PetProfileViewModel viewModel;
  final ScheduleViewModel? scheduleViewModel;
  final String? Function(String type)? imageForPet;
  final Map<String, List<String>> petGroups;
  final VoidCallback? onRetryCatalog;

  Future<void> _edit(BuildContext context, [PetProfile? pet]) async {
    final types = {
      ...petGroups.values.expand((types) => types),
      if (pet != null) pet.type,
    }.toList();
    if (types.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Daftar jenis hewan belum dimuat.'),
          action: onRetryCatalog == null
              ? null
              : SnackBarAction(label: 'Coba lagi', onPressed: onRetryCatalog!),
        ),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _PetEditor(viewModel: viewModel, petTypes: types, initial: pet),
    );
  }

  Future<bool> _delete(BuildContext context, PetProfile pet) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus profil ${pet.name}?'),
        content: const Text('Jadwal yang sudah dibuat tetap tersimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return false;
    return viewModel.delete(pet.id);
  }

  Future<void> _schedule(BuildContext context, PetProfile pet) async {
    final schedules = scheduleViewModel;
    if (schedules == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleFormPage(
          viewModel: schedules,
          selectedPet: pet,
          petGroups: petGroups,
          petProfiles: viewModel,
        ),
      ),
    );
    if (!context.mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(schedules.reminderMessage ?? 'Jadwal ditambahkan.'),
      ),
    );
  }

  void _openDetail(BuildContext context, String id) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final pet = viewModel.profiles
                .where((pet) => pet.id == id)
                .firstOrNull;
            if (pet == null) {
              return const Scaffold(
                body: Center(child: Text('Profil hewan sudah dihapus.')),
              );
            }
            return _PetDetailPage(
              pet: pet,
              photo: _photoFor(pet),
              petGroup: petGroups.keys
                  .where((group) => petGroups[group]!.contains(pet.type))
                  .firstOrNull,
              busy: viewModel.busy,
              error: viewModel.errorMessage,
              onEdit: () => _edit(context, pet),
              onDelete: () async {
                final deleted = await _delete(context, pet);
                if (deleted && context.mounted) Navigator.of(context).pop();
              },
              onSchedule: scheduleViewModel == null
                  ? null
                  : () => _schedule(context, pet),
            );
          },
        ),
      ),
    );
  }

  String? _photoFor(PetProfile pet) =>
      pet.type == 'Kucing' ? _catPortrait : imageForPet?.call(pet.type);

  Widget _addButton(BuildContext context) => FilledButton.icon(
    key: const Key('add-pet-profile'),
    onPressed: viewModel.busy ? null : () => _edit(context),
    icon: const Icon(Icons.add_rounded),
    label: const Text('Tambah hewan'),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil Hewan')),
    body: ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final pets = viewModel.profiles;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                if (viewModel.busy) const LinearProgressIndicator(),
                if (viewModel.errorMessage case final error?) ...[
                  Text(error, style: TextStyle(color: colors.error)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: viewModel.busy ? null : viewModel.load,
                      child: const Text('Muat ulang'),
                    ),
                  ),
                ],
                if (pets.isEmpty && !viewModel.busy) ...[
                  _PetEmpty(addButton: _addButton(context)),
                ] else if (pets.isNotEmpty) ...[
                  Text(
                    'Hewan peliharaanmu',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 14),
                  for (final pet in pets)
                    Padding(
                      key: ValueKey(pet.id),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: colors.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: 12,
                            right: 6,
                          ),
                          minVerticalPadding: 12,
                          leading: SizedBox.square(
                            dimension: 50,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _PetPhoto(path: _photoFor(pet)),
                            ),
                          ),
                          title: Text(pet.name),
                          subtitle: Text(pet.type),
                          onTap: () => _openDetail(context, pet.id),
                          trailing: _PetMenu(
                            name: pet.name,
                            enabled: !viewModel.busy,
                            onEdit: () => _edit(context, pet),
                            onDelete: () => _delete(context, pet),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _addButton(context),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _PetMenu extends StatelessWidget {
  const _PetMenu({
    required this.name,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;
  final bool enabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => PopupMenuButton<bool>(
    tooltip: 'Kelola $name',
    enabled: enabled,
    icon: const Icon(Icons.more_horiz_rounded),
    onSelected: (edit) => edit ? onEdit() : onDelete(),
    itemBuilder: (_) => const [
      PopupMenuItem(value: true, child: Text('Edit profil hewan')),
      PopupMenuItem(value: false, child: Text('Hapus profil hewan')),
    ],
  );
}

class _PetEmpty extends StatelessWidget {
  const _PetEmpty({required this.addButton});

  final Widget addButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const _PetPortrait(photo: _catPortrait, cutout: true),
        const SizedBox(height: 26),
        Text(
          'Belum ada profil hewan.',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Tambahkan hewanmu supaya nama dan jenisnya bisa langsung dipakai saat membuat jadwal.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        addButton,
      ],
    );
  }
}

class _PetDetailPage extends StatelessWidget {
  const _PetDetailPage({
    required this.pet,
    required this.photo,
    required this.petGroup,
    required this.busy,
    required this.error,
    required this.onEdit,
    required this.onDelete,
    this.onSchedule,
  });

  final PetProfile pet;
  final String? photo;
  final String? petGroup;
  final bool busy;
  final String? error;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onSchedule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail hewan'),
        actions: [
          _PetMenu(
            name: pet.name,
            enabled: !busy,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            children: [
              _PetPortrait(photo: photo, cutout: photo == _catPortrait),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(20),
                  ),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(pet.name, style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 4),
                      Text(
                        photo == null ? pet.type : 'Ilustrasi jenis hewan',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final tileWidth =
                              constraints.maxWidth < 276 ||
                                  MediaQuery.textScalerOf(context).scale(14) >
                                      19
                              ? constraints.maxWidth
                              : (constraints.maxWidth - 10) / 2;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              SizedBox(
                                width: tileWidth,
                                child: _PetFact(
                                  icon: Icons.pets_outlined,
                                  label: 'Jenis',
                                  value: pet.type,
                                ),
                              ),
                              if (petGroup case final group?)
                                SizedBox(
                                  width: tileWidth,
                                  child: _PetFact(
                                    icon: Icons.category_outlined,
                                    label: 'Kelompok',
                                    value: group,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      if (pet.note.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Catatan Hewan',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(pet.note, style: theme.textTheme.bodyMedium),
                      ],
                      if (error case final message?) ...[
                        const SizedBox(height: 12),
                        Text(message, style: TextStyle(color: colors.error)),
                      ],
                      if (onSchedule case final action?) ...[
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          key: const Key('schedule-from-pet-profile'),
                          onPressed: busy ? null : action,
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                          ),
                          label: const Text('Buat jadwal perawatan'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PetPortrait extends StatelessWidget {
  const _PetPortrait({required this.photo, required this.cutout});

  final String? photo;
  final bool cutout;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = (constraints.maxWidth * .74).clamp(170.0, 280.0);
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(20),
            bottom: Radius.elliptical(126, 11),
          ),
          child: SizedBox(
            width: constraints.maxWidth,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: colors.primaryContainer),
                if (cutout)
                  Align(
                    alignment: const Alignment(0, .78),
                    child: Container(
                      width: height * .90,
                      height: 26,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: .30),
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.all(
                          Radius.elliptical(height * .45, 13),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: cutout ? const EdgeInsets.all(10) : EdgeInsets.zero,
                  child: _PetPhoto(path: photo, cutout: cutout),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PetPhoto extends StatelessWidget {
  const _PetPhoto({this.path, this.cutout = false});

  final String? path;
  final bool cutout;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fallback = ColoredBox(
      color: colors.primaryContainer,
      child: Center(
        child: Icon(Icons.pets_outlined, color: colors.onPrimaryContainer),
      ),
    );
    if (path case final asset?) {
      return Image.asset(
        asset,
        fit: cutout ? BoxFit.contain : BoxFit.cover,
        alignment: const Alignment(0, -.30),
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return fallback;
  }
}

class _PetFact extends StatelessWidget {
  const _PetFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.onPrimaryContainer, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PetEditor extends StatefulWidget {
  const _PetEditor({
    required this.viewModel,
    required this.petTypes,
    this.initial,
  });

  final PetProfileViewModel viewModel;
  final PetProfile? initial;
  final List<String> petTypes;

  @override
  State<_PetEditor> createState() => _PetEditorState();
}

class _PetEditorState extends State<_PetEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _note = TextEditingController(text: widget.initial?.note);
  late String _type = widget.initial?.type ?? widget.petTypes.first;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final success = await widget.viewModel.save(
      PetProfile(
        id: widget.initial?.id ?? '',
        name: _name.text,
        type: _type,
        note: _note.text,
      ),
    );
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error =
            widget.viewModel.errorMessage ?? 'Coba lagi setelah daftar dimuat.';
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text(
        widget.initial == null ? 'Tambah hewan' : 'Edit profil hewan',
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('pet-profile-name'),
              controller: _name,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama hewan'),
              maxLength: 40,
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Isi nama hewan terlebih dahulu.'
                  : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jenis hewan'),
              items: [
                for (final type in widget.petTypes)
                  DropdownMenuItem(value: type, child: Text(type)),
              ],
              onChanged: _saving
                  ? null
                  : (type) {
                      if (type != null) setState(() => _type = type);
                    },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('pet-profile-note'),
              controller: _note,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              maxLength: PetProfile.maxNoteLength,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Catatan hewan (opsional)',
                hintText: 'Misalnya, terakhir vaksin 10 Desember',
                alignLabelWithHint: true,
              ),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Menyimpan…' : 'Simpan profil'),
        ),
      ],
    ),
  );
}
