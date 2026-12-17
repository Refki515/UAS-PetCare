import 'package:flutter/material.dart';

import '../model/care_schedule.dart';
import '../viewmodel/schedule_viewmodel.dart';
import '../viewmodel/pet_profile_viewmodel.dart';
import 'schedule_form_page.dart';
import 'wikimedia_pet_photo.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({
    super.key,
    required this.viewModel,
    this.historyAction,
    this.onSimulateReminder,
    this.petProfiles,
    required this.petGroups,
    this.onRetryCatalog,
  });
  final ScheduleViewModel viewModel;
  final Widget? historyAction;
  final ValueChanged<CareSchedule>? onSimulateReminder;
  final PetProfileViewModel? petProfiles;
  final Map<String, List<String>> petGroups;
  final VoidCallback? onRetryCatalog;
<<<<<<< Updated upstream

  Future<void> _openForm(BuildContext context, [CareSchedule? schedule]) async {
=======

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final _selectedIds = <String>{};
  bool _selecting = false;

  ScheduleViewModel get viewModel => widget.viewModel;

  void _toggleSelection(String id) {
    setState(() {
      _selecting = true;
      if (!_selectedIds.add(id)) _selectedIds.remove(id);
    });
  }

  void _stopSelecting() {
    setState(() {
      _selecting = false;
      _selectedIds.clear();
    });
  }

  Future<void> _openForm(BuildContext context, [CareSchedule? schedule]) async {
    final petGroups = widget.petGroups;
    final petProfiles = widget.petProfiles;
    final onRetryCatalog = widget.onRetryCatalog;
>>>>>>> Stashed changes
    if (schedule == null &&
        petGroups.isEmpty &&
        (petProfiles?.profiles.isEmpty ?? true)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Daftar jenis hewan belum dimuat.'),
          action: onRetryCatalog == null
              ? null
<<<<<<< Updated upstream
              : SnackBarAction(label: 'Coba lagi', onPressed: onRetryCatalog!),
=======
              : SnackBarAction(label: 'Coba lagi', onPressed: onRetryCatalog),
>>>>>>> Stashed changes
        ),
      );
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleFormPage(
          viewModel: viewModel,
          initial: schedule,
          petGroups: petGroups,
          petProfiles: schedule == null ? petProfiles : null,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viewModel.reminderMessage ??
                (schedule == null
                    ? 'Jadwal ditambahkan.'
                    : 'Perubahan jadwal disimpan.'),
          ),
        ),
      );
    }
  }

  Future<void> _deleteSelected(List<CareSchedule> schedules) async {
    if (viewModel.isSaving || schedules.isEmpty) return;
    final count = schedules.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus $count jadwal?'),
        content: const Text('Jadwal yang dipilih akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: const Key('confirm-delete-schedules'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final success = await viewModel.deleteSelected(schedules);
    if (!mounted) return;
    final remaining = viewModel.schedules
        .map((schedule) => schedule.id)
        .toSet();
    setState(() {
      _selectedIds.retainAll(remaining);
      if (_selectedIds.isEmpty) _selecting = false;
    });
    final deleted = schedules
        .where((item) => !remaining.contains(item.id))
        .length;
    final feedback = deleted == count
        ? '$deleted jadwal dihapus.'
        : deleted > 0
        ? '$deleted dari $count jadwal dihapus. Coba hapus sisanya lagi.'
        : success
        ? 'Jadwal dihapus.'
        : 'Jadwal belum bisa dihapus. Coba lagi.';
    final reminder = viewModel.reminderMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(reminder == null ? feedback : '$feedback $reminder'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final schedules = viewModel.filteredSchedules;
      final selected = schedules
          .where((schedule) => _selectedIds.contains(schedule.id))
          .toList();
      final allSelected =
          schedules.isNotEmpty && selected.length == schedules.length;
      return ListView(
        key: const PageStorageKey('schedule-scroll'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jadwal perawatan',
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              if (widget.historyAction case final action?) action,
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Sedikit perhatian, setiap hari.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('add-schedule'),
            onPressed: viewModel.isSaving || _selecting
                ? null
                : () => _openForm(context),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Tambah jadwal'),
          ),
          const SizedBox(height: 18),
          const _PreviewNote(),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in [
                (ScheduleFilter.pending, 'Belum selesai'),
                (ScheduleFilter.completed, 'Selesai'),
                (ScheduleFilter.all, 'Semua'),
              ])
                ChoiceChip(
                  key: Key('schedule-filter-${option.$1.name}'),
                  label: Text(option.$2),
                  selected: viewModel.filter == option.$1,
                  onSelected: viewModel.isSaving
                      ? null
                      : (_) {
                          _stopSelecting();
                          viewModel.setFilter(option.$1);
                        },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            viewModel.filter == ScheduleFilter.completed
                ? '${viewModel.completedCount} perawatan selesai'
                : viewModel.filter == ScheduleFilter.all
                ? '${viewModel.schedules.length} jadwal perawatan'
                : '${viewModel.pendingCount} perawatan belum selesai',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (schedules.isNotEmpty && !viewModel.isLoading)
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!_selecting)
                  TextButton.icon(
                    key: const Key('select-schedules'),
                    onPressed: viewModel.isSaving
                        ? null
                        : () => setState(() => _selecting = true),
                    icon: const Icon(Icons.checklist_rounded, size: 20),
                    label: const Text('Pilih jadwal'),
                  )
                else ...[
                  TextButton(
                    key: const Key('select-all-schedules'),
                    onPressed: viewModel.isSaving
                        ? null
                        : () => setState(() {
                            _selectedIds.clear();
                            if (!allSelected) {
                              _selectedIds.addAll(
                                schedules.map((item) => item.id),
                              );
                            }
                          }),
                    child: Text(
                      allSelected ? 'Batalkan pilihan' : 'Pilih semua',
                    ),
                  ),
                  TextButton(
                    onPressed: viewModel.isSaving ? null : _stopSelecting,
                    child: const Text('Selesai memilih'),
                  ),
                  FilledButton.tonalIcon(
                    key: const Key('delete-selected-schedules'),
                    onPressed: selected.isEmpty || viewModel.isSaving
                        ? null
                        : () => _deleteSelected(selected),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    label: Text('Hapus (${selected.length})'),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 16),
          if (viewModel.isLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (viewModel.errorMessage != null &&
              viewModel.schedules.isEmpty)
            _ScheduleEmpty(
              title: 'Jadwal belum bisa dimuat',
              message: viewModel.errorMessage!,
              action: 'Coba lagi',
              onPressed: viewModel.load,
            )
          else if (schedules.isEmpty)
            _ScheduleEmpty(
              title: viewModel.filter == ScheduleFilter.completed
                  ? 'Belum ada perawatan selesai'
                  : 'Belum ada jadwal',
              message: viewModel.filter == ScheduleFilter.completed
                  ? 'Tandai kegiatan yang sudah kamu lakukan. Riwayatnya akan muncul di sini.'
                  : 'Atur waktu untuk memberi makan, merawat bulu, atau membersihkan kandang.',
              action: viewModel.filter == ScheduleFilter.completed
                  ? null
                  : 'Buat jadwal pertama',
              onPressed: () => _openForm(context),
            )
          else
            for (var i = 0; i < schedules.length; i++) ...[
              if (i == 0 ||
                  !_sameDay(
                    schedules[i - 1].scheduledAt,
                    schedules[i].scheduledAt,
                  ))
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 18, bottom: 10),
                  child: Text(
                    scheduleDate(schedules[i].scheduledAt),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ScheduleCard(
                  schedule: schedules[i],
                  enabled: !viewModel.isSaving,
                  selecting: _selecting,
                  selected: _selectedIds.contains(schedules[i].id),
                  onSelect: () => _toggleSelection(schedules[i].id),
                  onCompleted: () async {
                    final success = await viewModel.toggleCompleted(
                      schedules[i],
                    );
                    if (success &&
                        context.mounted &&
                        viewModel.reminderMessage != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(viewModel.reminderMessage!)),
                      );
                    } else if (!success && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            viewModel.errorMessage ??
                                'Perubahan belum tersimpan.',
                          ),
                        ),
                      );
                    }
                  },
                  onSimulate:
                      widget.onSimulateReminder == null ||
                          schedules[i].isCompleted
                      ? null
                      : () => widget.onSimulateReminder!(schedules[i]),
                  onEdit: () => _openForm(context, schedules[i]),
                ),
              ),
            ],
        ],
      );
    },
  );
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _PreviewNote extends StatelessWidget {
  const _PreviewNote();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFEED5),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 18, color: Color(0xFF80501C)),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            'Aktifkan pengingat pada jadwal untuk menerima notifikasi di perangkat ini.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF80501C),
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.schedule,
    required this.enabled,
    required this.onCompleted,
    required this.onEdit,
    required this.selecting,
    required this.selected,
    required this.onSelect,
    this.onSimulate,
  });
  final CareSchedule schedule;
  final bool enabled;
  final VoidCallback onCompleted;
  final VoidCallback onEdit;
  final bool selecting;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback? onSimulate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final overdue =
        !schedule.isCompleted && schedule.scheduledAt.isBefore(DateTime.now());
    return Container(
      key: ValueKey('schedule-${schedule.id}'),
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 12),
      decoration: BoxDecoration(
        color: selected ? colors.primaryContainer : Colors.white,
        border: Border.all(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: WikimediaPetPhoto(
                  petType: schedule.petType,
                  width: 44,
                  height: 48,
                  showCredit: false,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(schedule.petName, style: theme.textTheme.titleSmall),
                    Text(
                      schedule.petType,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!selecting)
                PopupMenuButton<String>(
                  key: ValueKey('schedule-menu-${schedule.id}'),
                  tooltip: 'Pilihan jadwal ${schedule.petName}',
                  enabled: enabled,
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_horiz, size: 22),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else if (value == 'preview') {
                      onSimulate?.call();
                    } else {
                      onSelect();
                    }
                  },
                  itemBuilder: (_) => [
                    if (!schedule.isCompleted)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit jadwal'),
                      ),
                    if (onSimulate != null)
                      const PopupMenuItem(
                        value: 'preview',
                        child: Text('Simulasikan pengingat'),
                      ),
                    const PopupMenuItem(
                      value: 'select',
                      child: Text('Pilih jadwal ini'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(schedule.activity, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          scheduleTime(schedule.scheduledAt),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: overdue
                                ? const Color(0xFFB13C32)
                                : colors.onPrimaryContainer,
                          ),
                        ),
                        if (schedule.isCompleted)
                          const Text(
                            'Selesai',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF38704A),
                            ),
                          )
                        else if (overdue)
                          const Text(
                            'Terlewat',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFB13C32),
                            ),
                          )
                        else if (schedule.reminderEnabled)
                          Icon(
                            Icons.notifications_none,
                            size: 17,
                            color: colors.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey(
                  selecting
                      ? 'schedule-select-${schedule.id}'
                      : 'schedule-complete-${schedule.id}',
                ),
                tooltip: selecting
                    ? (selected ? 'Batalkan pilihan' : 'Pilih jadwal')
                    : schedule.isCompleted
                    ? 'Tandai belum selesai'
                    : 'Tandai perawatan selesai',
                isSelected: selecting ? selected : null,
                onPressed: enabled
                    ? (selecting ? onSelect : onCompleted)
                    : null,
                icon: Icon(
                  selecting
                      ? (selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked)
                      : (schedule.isCompleted
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked),
                  color: selecting && selected
                      ? colors.onPrimaryContainer
                      : !selecting && schedule.isCompleted
                      ? const Color(0xFF38704A)
                      : colors.outline,
                  size: 28,
                ),
              ),
            ],
          ),
          if (schedule.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                schedule.note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleEmpty extends StatelessWidget {
  const _ScheduleEmpty({
    required this.title,
    required this.message,
    required this.onPressed,
    this.action,
  });
  final String title;
  final String message;
  final String? action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 32),
      child: Column(
        children: [
          Icon(
            Icons.event_note_outlined,
            size: 42,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            TextButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}
