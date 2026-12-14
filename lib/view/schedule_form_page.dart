import 'package:flutter/material.dart';

import '../model/care_schedule.dart';
import '../model/pet_profile.dart';
import '../viewmodel/pet_profile_viewmodel.dart';
import '../viewmodel/schedule_viewmodel.dart';

class ScheduleFormPage extends StatefulWidget {
  const ScheduleFormPage({
    super.key,
    required this.viewModel,
    required this.petGroups,
    this.initial,
    this.selectedPet,
    this.petProfiles,
  });
  final ScheduleViewModel viewModel;
  final CareSchedule? initial;
  final Map<String, List<String>> petGroups;
  final PetProfile? selectedPet;
  final PetProfileViewModel? petProfiles;

  @override
  State<ScheduleFormPage> createState() => _ScheduleFormPageState();
}

class _ScheduleFormPageState extends State<ScheduleFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _petTypeField = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _nameController;
  late final TextEditingController _noteController;
  late String _petType;
  late final Map<String, String?> _petOptions;
  late String _activity;
  late DateTime _scheduledAt;
  late bool _reminder;
  bool _saving = false;
  String? _timeError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(
      text: initial?.petName ?? widget.selectedPet?.name,
    );
    _noteController = TextEditingController(text: initial?.note ?? '');
    _petOptions = {
      for (final entry in widget.petGroups.entries)
        for (final type in entry.value) type: entry.key,
    };
    for (final type in [
      initial?.petType,
      widget.selectedPet?.type,
      ...?widget.petProfiles?.profiles.map((pet) => pet.type),
    ].whereType<String>()) {
      _petOptions.putIfAbsent(type, () => null);
    }
    _petType =
        initial?.petType ?? widget.selectedPet?.type ?? _petOptions.keys.first;
    _activity = initial?.activity ?? scheduleActivities.first;
    _scheduledAt =
        initial?.scheduledAt ?? DateTime.now().add(const Duration(hours: 1));
    _reminder = initial?.reminderEnabled ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _choosePet(List<PetProfile> pets) async {
    final selected = await showDialog<PetProfile>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Pilih hewan tersimpan'),
        children: [
          for (final pet in pets)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, pet),
              child: Text('${pet.name} · ${pet.type}'),
            ),
        ],
      ),
    );
    if (!mounted || selected == null || _saving) return;
    _petOptions.putIfAbsent(selected.type, () => null);
    _nameController.text = selected.name;
    setState(() => _petType = selected.type);
    _petTypeField.currentState?.didChange(selected.type);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: _scheduledAt.isBefore(today) ? today : _scheduledAt,
      firstDate: today,
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Pilih tanggal perawatan',
      confirmText: 'Pilih',
      cancelText: 'Batal',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _scheduledAt = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _scheduledAt.hour,
        _scheduledAt.minute,
      );
      _timeError = null;
    });
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
      helpText: 'Pilih jam perawatan',
      confirmText: 'Pilih',
      cancelText: 'Batal',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _scheduledAt = DateTime(
        _scheduledAt.year,
        _scheduledAt.month,
        _scheduledAt.day,
        selected.hour,
        selected.minute,
      );
      _timeError = null;
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (!_scheduledAt.isAfter(DateTime.now())) {
      setState(() => _timeError = 'Pilih tanggal dan jam yang belum lewat.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final success = await widget.viewModel.save(
      CareSchedule(
        id: widget.initial?.id ?? '',
        petName: _nameController.text,
        petType: _petType,
        activity: _activity,
        scheduledAt: _scheduledAt,
        note: _noteController.text,
        reminderEnabled: _reminder,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.viewModel.errorMessage ?? 'Jadwal belum bisa disimpan.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? 'Tambah jadwal' : 'Edit jadwal'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Form(
            key: _formKey,
            child: ListView(
              key: const Key('schedule-form-scroll'),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(
                  'Waktu untuk merawat',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Atur kegiatan kecil untuk teman kesayanganmu.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                if (widget.petProfiles case final profiles?)
                  ListenableBuilder(
                    listenable: profiles,
                    builder: (context, _) {
                      final pets = profiles.profiles;
                      if (pets.isEmpty) return const SizedBox.shrink();
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const Key('choose-saved-pet'),
                          onPressed: _saving ? null : () => _choosePet(pets),
                          icon: const Icon(Icons.pets_outlined, size: 18),
                          label: const Text('Pilih hewan tersimpan'),
                        ),
                      );
                    },
                  ),
                TextFormField(
                  key: const Key('schedule-pet-name'),
                  controller: _nameController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: 'Nama hewan',
                    hintText: 'Misalnya, Milo',
                    counterText: '',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Isi nama hewan terlebih dahulu.'
                      : null,
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  key: _petTypeField,
                  initialValue: _petType,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Jenis hewan'),
                  items: [
                    for (final entry in _petOptions.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(
                          entry.value == null
                              ? entry.key
                              : '${entry.key} (${entry.value})',
                        ),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _petType = value!),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  key: const Key('schedule-activity'),
                  initialValue: _activity,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kegiatan perawatan',
                  ),
                  items: [
                    for (final activity in scheduleActivities)
                      DropdownMenuItem(value: activity, child: Text(activity)),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _activity = value!),
                ),
                const SizedBox(height: 24),
                Text('Kapan dilakukan?', style: theme.textTheme.titleSmall),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final date = _DateTimeButton(
                      key: const Key('schedule-date'),
                      icon: Icons.calendar_today_outlined,
                      label: 'Tanggal',
                      value: scheduleDate(_scheduledAt),
                      onTap: _saving ? null : _pickDate,
                    );
                    final time = _DateTimeButton(
                      key: const Key('schedule-time'),
                      icon: Icons.access_time,
                      label: 'Jam',
                      value: scheduleTime(_scheduledAt),
                      onTap: _saving ? null : _pickTime,
                    );
                    if (constraints.maxWidth < 300 ||
                        MediaQuery.textScalerOf(context).scale(14) > 19) {
                      return Column(
                        children: [date, const SizedBox(height: 12), time],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(flex: 3, child: date),
                        const SizedBox(width: 12),
                        Expanded(flex: 2, child: time),
                      ],
                    );
                  },
                ),
                if (_timeError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _timeError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('schedule-note'),
                  controller: _noteController,
                  enabled: !_saving,
                  maxLines: 3,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Apa yang perlu disiapkan?',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: Colors.white,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: SwitchListTile(
                    key: const Key('schedule-reminder'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    title: const Text('Pengingat'),
                    subtitle: const Text(
                      'Pengingat dijadwalkan pada perangkat ini.',
                    ),
                    value: _reminder,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _reminder = value),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('save-schedule'),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          widget.initial == null
                              ? 'Simpan jadwal'
                              : 'Simpan perubahan',
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateTimeButton extends StatelessWidget {
  const _DateTimeButton({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, size: 19, color: theme.colorScheme.onPrimaryContainer),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(value, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
