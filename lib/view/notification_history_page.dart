import 'package:flutter/material.dart';

import '../model/care_schedule.dart';
import '../model/reminder_history.dart';
import '../viewmodel/notification_history_viewmodel.dart';

class NotificationHistoryButton extends StatelessWidget {
  const NotificationHistoryButton({
    super.key,
    required this.viewModel,
    required this.onPressed,
  });
  final NotificationHistoryViewModel viewModel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) => IconButton(
      tooltip: 'Riwayat notifikasi',
      onPressed: onPressed,
      icon: Badge(
        key: const Key('notification-unread-badge'),
        isLabelVisible: viewModel.unreadCount > 0,
        label: Text(
          viewModel.unreadCount > 99 ? '99+' : '${viewModel.unreadCount}',
        ),
        backgroundColor: const Color(0xFFB85F1C),
        child: const Icon(Icons.notifications_none_outlined, size: 25),
      ),
    ),
  );
}

class NotificationHistoryPage extends StatelessWidget {
  const NotificationHistoryPage({
    super.key,
    required this.viewModel,
    this.onOpenSchedules,
  });
  final NotificationHistoryViewModel viewModel;
  final VoidCallback? onOpenSchedules;

  void _showError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(viewModel.errorMessage ?? 'Perubahan belum berhasil.'),
      ),
    );
  }

  void _openSchedules(BuildContext context) {
    Navigator.of(context).pop();
    onOpenSchedules?.call();
  }

  Future<void> _openEntry(
    BuildContext context,
    ReminderHistoryEntry entry,
  ) async {
    if (!entry.isRead) {
      final success = await viewModel.setRead(entry.id, true);
      if (!context.mounted) return;
      if (!success) {
        _showError(context);
        return;
      }
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => _ReminderDetails(
        entry: entry.copyWith(isRead: true),
        onOpenSchedules: onOpenSchedules == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                _openSchedules(context);
              },
      ),
    );
  }

  Future<void> _clear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: const Text(
          'Semua catatan pengingat akan dihapus. Jadwal perawatanmu tetap tersedia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: const Key('confirm-clear-history'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Hapus semua',
              style: TextStyle(color: Color(0xFFB13C32)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final success = await viewModel.clear();
    if (!context.mounted) return;
    if (!success) {
      _showError(context);
      return;
    }
  }

  Future<void> _delete(BuildContext context, ReminderHistoryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan pengingat?'),
        content: Text(
          'Hapus riwayat ${entry.schedule.activity.toLowerCase()} untuk ${entry.schedule.petName}? Jadwalnya tetap tersedia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFB13C32)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final success = await viewModel.delete(entry.id);
    if (!success && context.mounted) {
      _showError(context);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final entries = viewModel.filteredEntries;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notifikasi'),
          actions: [
            PopupMenuButton<String>(
              key: const Key('history-actions'),
              tooltip: 'Pilihan riwayat',
              enabled: !viewModel.isSaving && viewModel.entries.isNotEmpty,
              onSelected: (_) => _clear(context),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'clear',
                  child: Text('Hapus semua riwayat'),
                ),
              ],
            ),
          ],
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              key: const PageStorageKey('notification-history-scroll'),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Text('Riwayat pengingat', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  'Catatan kecil untuk perawatan yang lebih teratur.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Riwayat membedakan hasil penjadwalan dan notifikasi yang terdeteksi tampil.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      '${viewModel.unreadCount} belum dibaca',
                      key: const Key('history-unread-count'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('history-mark-all-read'),
                      onPressed:
                          viewModel.isSaving || viewModel.unreadCount == 0
                          ? null
                          : () async {
                              final success = await viewModel.markAllRead();
                              if (!success && context.mounted) {
                                _showError(context);
                              }
                            },
                      icon: const Icon(Icons.done_all, size: 18),
                      label: const Text('Tandai semua dibaca'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final option in [
                      (HistoryFilter.all, 'Semua'),
                      (HistoryFilter.unread, 'Belum dibaca'),
                      (HistoryFilter.read, 'Dibaca'),
                    ])
                      ChoiceChip(
                        key: Key('history-filter-${option.$1.name}'),
                        label: Text(option.$2),
                        selected: viewModel.filter == option.$1,
                        onSelected: (_) => viewModel.setFilter(option.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                if (viewModel.isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (viewModel.errorMessage != null &&
                    viewModel.entries.isEmpty)
                  _HistoryEmpty(
                    title: 'Riwayat belum bisa dimuat',
                    message: viewModel.errorMessage!,
                    action: 'Coba lagi',
                    onPressed: viewModel.load,
                  )
                else if (entries.isEmpty)
                  _HistoryEmpty(
                    title: viewModel.entries.isEmpty
                        ? 'Belum ada riwayat'
                        : viewModel.filter == HistoryFilter.unread
                        ? 'Semua sudah dibaca'
                        : 'Belum ada riwayat dibaca',
                    message: viewModel.entries.isEmpty
                        ? 'Buka pilihan pada jadwal, lalu pilih Simulasikan pengingat untuk mencobanya.'
                        : viewModel.filter == HistoryFilter.unread
                        ? 'Tidak ada pengingat yang belum kamu buka.'
                        : 'Ketuk catatan pengingat untuk melihat detailnya.',
                    action: onOpenSchedules == null ? null : 'Buka jadwal',
                    onPressed: () => _openSchedules(context),
                  )
                else
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i == 0 ||
                        reminderHistoryDate(entries[i - 1].recordedAt) !=
                            reminderHistoryDate(entries[i].recordedAt))
                      Padding(
                        padding: EdgeInsets.only(
                          top: i == 0 ? 0 : 16,
                          bottom: 10,
                        ),
                        child: Text(
                          reminderHistoryDate(entries[i].recordedAt),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _HistoryCard(
                        entry: entries[i],
                        enabled: !viewModel.isSaving,
                        onTap: () => _openEntry(context, entries[i]),
                        onReadChanged: () async {
                          final success = await viewModel.setRead(
                            entries[i].id,
                            !entries[i].isRead,
                          );
                          if (!success && context.mounted) {
                            _showError(context);
                          }
                        },
                        onDelete: () => _delete(context, entries[i]),
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.entry,
    required this.enabled,
    required this.onTap,
    required this.onReadChanged,
    required this.onDelete,
  });
  final ReminderHistoryEntry entry;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onReadChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      key: ValueKey('history-entry-${entry.id}'),
      color: entry.isRead ? Colors.white : const Color(0xFFFFF8ED),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: entry.isRead ? colors.outlineVariant : const Color(0xFFE7CEAA),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  _petImage(entry.schedule.petType),
                  width: 42,
                  height: 46,
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stackTrace) => const SizedBox(
                    width: 42,
                    height: 46,
                    child: Icon(Icons.pets_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.schedule.petName,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 5),
                    Text(entry.message, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          scheduleTime(entry.recordedAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          entry.statusLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          entry.isRead ? 'Dibaca' : 'Belum dibaca',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: entry.isRead
                                ? FontWeight.w400
                                : FontWeight.w600,
                            color: entry.isRead
                                ? colors.onSurfaceVariant
                                : colors.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                key: ValueKey('history-entry-menu-${entry.id}'),
                tooltip: 'Pilihan pengingat ${entry.schedule.petName}',
                enabled: enabled,
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_horiz, size: 20),
                onSelected: (value) =>
                    value == 'read' ? onReadChanged() : onDelete(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'read',
                    child: Text(
                      entry.isRead ? 'Tandai belum dibaca' : 'Tandai dibaca',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus riwayat'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderDetails extends StatelessWidget {
  const _ReminderDetails({required this.entry, this.onOpenSchedules});
  final ReminderHistoryEntry entry;
  final VoidCallback? onOpenSchedules;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final schedule = entry.schedule;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Detail pengingat',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('close-history-detail'),
                    tooltip: 'Tutup detail',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(entry.message, style: theme.textTheme.titleMedium),
              const SizedBox(height: 20),
              for (final row in [
                ('Hewan', '${schedule.petName} · ${schedule.petType}'),
                (
                  'Waktu perawatan',
                  '${scheduleDate(schedule.scheduledAt)} · ${scheduleTime(schedule.scheduledAt)}',
                ),
                (
                  'Dicatat',
                  '${reminderHistoryDate(entry.recordedAt)} · ${scheduleTime(entry.recordedAt)}',
                ),
                ('Status', 'Dibaca'),
                ('Sumber', entry.sourceLabel),
                ('Status', entry.statusLabel),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.$1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(row.$2, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              if (schedule.note.isNotEmpty) ...[
                Text(
                  'Catatan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(schedule.note, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 20),
              ],
              const Divider(),
              const SizedBox(height: 14),
              Text(
                'Detail ini menyimpan isi pengingat saat dicatat. Perubahan jadwal tidak mengubah riwayat lama.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (onOpenSchedules != null) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('history-open-schedules'),
                    onPressed: onOpenSchedules,
                    icon: const Icon(Icons.calendar_today_outlined, size: 19),
                    label: const Text('Lihat semua jadwal'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _petImage(String type) =>
    'assets/images/${switch (type) {
      'Anjing' => 'dog',
      'Kelinci' => 'rabbit',
      'Burung' => 'bird',
      _ => 'cat',
    }}.jpg';

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 28),
      child: Column(
        children: [
          Icon(
            Icons.notifications_none_outlined,
            size: 44,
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
            const SizedBox(height: 12),
            TextButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}
