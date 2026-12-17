import 'dart:async';

import 'package:flutter/material.dart';

import '../data/firestore_repositories.dart';
import '../data/guide_repository.dart';
import '../data/guide_changes_repository.dart';
import '../data/pet_profile_repository.dart';
import 'community_page.dart';
import 'guide_editor.dart';
import '../data/notification_service.dart';
import '../viewmodel/auth_viewmodel.dart';
import '../viewmodel/notification_history_viewmodel.dart';
import '../viewmodel/pet_profile_viewmodel.dart';
import 'notification_history_page.dart';
import 'profile_page.dart';
import 'wikimedia_pet_photo.dart';

import '../model/care_guide.dart';
import '../model/care_schedule.dart';
import '../model/reminder_history.dart';
import '../viewmodel/schedule_viewmodel.dart';
import 'schedule_page.dart';
import '../viewmodel/guide_viewmodel.dart';
import 'guide_pages.dart';
import 'pet_profiles_page.dart';
import 'petcare_chat_page.dart';
import 'widgets.dart';

const _profileTab = 4;

class PetCareShell extends StatefulWidget {
  const PetCareShell({
    super.key,
    this.authViewModel,
    this.guideRepository = const GuideRepository(),
    this.petProfileRepository,
  });
  final GuideRepository guideRepository;
  final AuthViewModel? authViewModel;
  final PetProfileRepository? petProfileRepository;
  @override
  State<PetCareShell> createState() => _PetCareShellState();
}

class _PetCareShellState extends State<PetCareShell>
    with WidgetsBindingObserver {
  String? get _uid => widget.authViewModel?.currentUser?.id;
  StreamSubscription<String>? _notificationSubscription;
  late final _viewModel = GuideViewModel(
    repository: widget.guideRepository,
    changesRepository: widget.authViewModel == null
        ? null
        : GuideChangesRepository(widget.authViewModel!.currentUser!.id),
  );
  late final _notificationViewModel = NotificationHistoryViewModel(
    repository: widget.authViewModel != null
        ? FirestoreHistoryRepository()
        : null,
  );
  late final AuthViewModel _authViewModel =
      widget.authViewModel ?? AuthViewModel();
  PetProfileViewModel? _petProfiles;
  late final _scheduleViewModel = ScheduleViewModel(
    isKnownPetType: (type) =>
        _viewModel.allPets.contains(type) ||
        (_petProfiles?.profiles.any((pet) => pet.type == type) ?? false),
    repository: widget.authViewModel != null
        ? FirestoreScheduleRepository()
        : null,
    scheduleReminder: widget.authViewModel == null ? null : _scheduleReminder,
    cancelReminder: (id) async {
      final uid = _uid;
      if (uid != null) {
        await NotificationService.instance.cancelCareNotification(uid, id);
      }
    },
  );

  @override
  void initState() {
    super.initState();
    final uid = _uid;
    final petRepository =
        widget.petProfileRepository ??
        (uid == null ? null : FirestorePetProfileRepository(uid));
    if (petRepository != null) {
      _petProfiles = PetProfileViewModel(
        petRepository,
        isKnownPetType: (type) => _viewModel.allPets.contains(type),
      );
      unawaited(_petProfiles!.load());
    }
    _viewModel.loadGuides();
    _scheduleViewModel.load();
    WidgetsBinding.instance.addObserver(this);
    _notificationSubscription = NotificationService.instance.opened.listen((_) {
      unawaited(_checkDisplayedNotifications());
    });
    unawaited(_loadHistory());
  }

  Future<void> _loadHistory() async {
    await _notificationViewModel.load();
    await _checkDisplayedNotifications();
  }

  Future<void> _checkDisplayedNotifications() async {
    final uid = _uid;
    if (uid == null || !mounted) return;
    final evidence = await NotificationService.instance.displayedNotifications(
      uid,
    );
    if (mounted) await _notificationViewModel.confirmDisplayed(evidence);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_checkDisplayedNotifications());
    }
  }

  Future<bool> _scheduleReminder(CareSchedule schedule) async {
    final uid = _uid;
    if (uid == null) return false;
    final event = _notificationViewModel.newEventId();
    final scheduled = await NotificationService.instance
        .scheduleCareNotification(schedule, uid: uid, eventId: event);
    if (mounted) {
      final recorded = await _notificationViewModel.recordScheduledReminder(
        schedule,
        event,
        scheduled,
      );
      if (!recorded && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status pengingat belum tersimpan di riwayat.'),
          ),
        );
      }
    }
    return scheduled;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_notificationSubscription?.cancel());
    _viewModel.dispose();
    _scheduleViewModel.dispose();
    _notificationViewModel.dispose();
    _petProfiles?.dispose();
    if (widget.authViewModel == null) {
      _authViewModel.dispose();
    }
    super.dispose();
  }

  Future<void> _deleteGuideAsAdmin(CareGuide guide) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Panduan?'),
        content: Text('Panduan "${guide.title}" akan dihapus dari daftar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await _viewModel.deleteGuide(guide.id);
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Panduan "${guide.title}" dihapus.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Panduan belum bisa dihapus. Periksa koneksi dan hak akses.',
          ),
        ),
      );
    }
  }

  void _openGuide(CareGuide guide) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final current = _viewModel.guideById(guide.id) ?? guide;
          final canManage = _authViewModel.isAdmin && !_viewModel.isSaving;
          return GuideDetailPage(
            guide: current,
            isBookmarked: _viewModel.isBookmarked(current.id),
            onToggleBookmark: _viewModel.canToggleBookmark
                ? () async {
                    final ok = await _viewModel.toggleBookmark(current.id);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Favorit belum bisa disimpan.'),
                        ),
                      );
                    }
                  }
                : null,
            onEdit: canManage
                ? () => openGuideEditor(context, _viewModel, initial: current)
                : null,
            onDelete: canManage && _viewModel.canDeleteGuide(current.id)
                ? () => _deleteGuideAsAdmin(current)
                : null,
          );
        },
      ),
    ),
  );

  void _openNotificationHistory({bool showAll = false}) {
    unawaited(_loadHistory());
    if (showAll) _notificationViewModel.setFilter(HistoryFilter.all);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NotificationHistoryPage(
          viewModel: _notificationViewModel,
          onOpenSchedules: () {
            _scheduleViewModel.setFilter(ScheduleFilter.all);
            _viewModel.selectTab(2);
          },
        ),
      ),
    );
  }

  Future<void> _simulateReminder(CareSchedule schedule) async {
    final uid = _uid;
    final event = _notificationViewModel.newEventId();
    final submitted =
        uid != null &&
        await NotificationService.instance.showInstantNotification(
          petName: schedule.petName,
          activity: schedule.activity,
          uid: uid,
          eventId: event,
        );
    final success = await _notificationViewModel.simulateReminder(
      schedule,
      eventId: event,
      status: uid == null
          ? ReminderStatus.unknown
          : submitted
          ? ReminderStatus.submitted
          : ReminderStatus.failed,
    );
    await _checkDisplayedNotifications();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? uid == null
                    ? 'Simulasi pengingat ditambahkan ke riwayat.'
                    : submitted
                    ? 'Pengingat diajukan ke perangkat.'
                    : 'Pengingat gagal ditampilkan. Status disimpan di riwayat.'
              : _notificationViewModel.errorMessage ??
                    'Pengingat belum berhasil.',
        ),
        action: success
            ? SnackBarAction(
                label: 'Lihat',
                onPressed: () => _openNotificationHistory(showAll: true),
              )
            : null,
      ),
    );
  }

  Widget _guidePanel(Widget content) {
    if (_viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_viewModel.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 36),
              const SizedBox(height: 12),
              Text(_viewModel.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _viewModel.loadGuides,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    return content;
  }

  void _openCommunity() {
    final account = _authViewModel.currentUser;
    if (account == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            CommunityPage(userId: account.id, authorName: account.name),
      ),
    );
  }

  void _openPetProfiles() {
    final petProfiles = _petProfiles;
    if (petProfiles == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) => PetProfilesPage(
            viewModel: petProfiles,
            scheduleViewModel: _scheduleViewModel,
            petGroups: _viewModel.availablePetGroups,
            onRetryCatalog: _viewModel.loadGuides,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final petProfiles = _petProfiles;
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return PopScope(
          canPop: _viewModel.activeTab == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _viewModel.showHome();
          },
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: IndexedStack(
                    index: _viewModel.activeTab,
                    children: [
                      _guidePanel(
                        HomePage(
                          viewModel: _viewModel,
                          scheduleViewModel: _scheduleViewModel,
                          notificationViewModel: _notificationViewModel,
                          onOpenNotificationHistory: _openNotificationHistory,
                          onGuideSelected: _openGuide,
                          onScheduleSelected: () => _viewModel.selectTab(2),
                          onOpenProfile: () =>
                              _viewModel.selectTab(_profileTab),
                          onOpenCommunity: _uid == null ? null : _openCommunity,
                        ),
                      ),
                      _guidePanel(
                        GuideListPage(
                          viewModel: _viewModel,
                          onGuideSelected: _openGuide,
                          isAdmin: _authViewModel.isAdmin,
                          onBack: _viewModel.openedFromHome
                              ? _viewModel.showHome
                              : null,
                        ),
                      ),
                      SchedulePage(
                        viewModel: _scheduleViewModel,
                        petGroups: _viewModel.availablePetGroups,
                        onRetryCatalog: _viewModel.loadGuides,
                        petProfiles: petProfiles,
                        historyAction: NotificationHistoryButton(
                          key: const Key('schedule-notification-history'),
                          viewModel: _notificationViewModel,
                          onPressed: _openNotificationHistory,
                        ),
                        onSimulateReminder: _simulateReminder,
                      ),
                      const PetCareChatPage(),
                      ProfilePage(
                        authViewModel: _authViewModel,
                        guideViewModel: _viewModel,
                        scheduleViewModel: _scheduleViewModel,
                        onOpenPetProfiles: petProfiles == null
                            ? null
                            : _openPetProfiles,
                      ),
<<<<<<< Updated upstream
                      if (petProfiles == null)
                        const Center(
                          child: Text('Masuk untuk melihat profil hewan.'),
                        )
                      else
                        PetProfilesPage(
                          viewModel: petProfiles,
                          scheduleViewModel: _scheduleViewModel,
                          imageForPet: _viewModel.imageForPet,
                          petGroups: _viewModel.availablePetGroups,
                          onRetryCatalog: _viewModel.loadGuides,
                        ),
=======
>>>>>>> Stashed changes
                    ],
                  ),
                ),
              ),
            ),
            bottomNavigationBar: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BottomNavigationBar(
                        type: BottomNavigationBarType.fixed,
                        currentIndex: _viewModel.activeTab,
                        onTap: _viewModel.selectTab,
                        backgroundColor: const Color(0xFF171717),
                        elevation: 0,
                        selectedItemColor: colors.primary,
                        unselectedItemColor: const Color(0xFFBBBBBB),
                        selectedFontSize: 11,
                        unselectedFontSize: 11,
                        items: [
                          BottomNavigationBarItem(
                            icon: const Icon(Icons.home_outlined),
                            activeIcon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.home_outlined,
                                size: 20,
                                color: colors.onPrimary,
                              ),
                            ),
                            label: 'Beranda',
                          ),
                          BottomNavigationBarItem(
                            icon: const Icon(Icons.menu_book_outlined),
                            activeIcon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.menu_book_outlined,
                                size: 20,
                                color: colors.onPrimary,
                              ),
                            ),
                            label: 'Panduan',
                          ),
                          BottomNavigationBarItem(
                            icon: const Icon(Icons.calendar_today_outlined),
                            activeIcon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.calendar_today_outlined,
                                size: 20,
                                color: colors.onPrimary,
                              ),
                            ),
                            label: 'Jadwal',
                          ),
                          BottomNavigationBarItem(
                            icon: const Icon(Icons.chat_bubble_outline_rounded),
                            activeIcon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 20,
                                color: colors.onPrimary,
                              ),
                            ),
                            label: 'Tanya',
                            tooltip: 'Tanya PetCare',
                          ),
                          BottomNavigationBarItem(
                            icon: const Icon(Icons.person_outline),
                            activeIcon: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.person_outline,
                                size: 20,
                                color: colors.onPrimary,
                              ),
                            ),
                            label: 'Profil',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.onGuideSelected,
    required this.viewModel,
    required this.scheduleViewModel,
    required this.onScheduleSelected,
    required this.onOpenProfile,
    this.onOpenCommunity,
    required this.notificationViewModel,
    required this.onOpenNotificationHistory,
  });
  final ValueChanged<CareGuide> onGuideSelected;
  final GuideViewModel viewModel;
  final ScheduleViewModel scheduleViewModel;
  final VoidCallback onScheduleSelected;
  final VoidCallback onOpenProfile;
  final VoidCallback? onOpenCommunity;
  final NotificationHistoryViewModel notificationViewModel;
  final VoidCallback onOpenNotificationHistory;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  String _selectedGroup = 'Semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    widget.viewModel.browse(query: _searchController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final featured = widget.viewModel.featuredGuide;
    final otherPopular = widget.viewModel.popularGuides;
    final groups = ['Semua', ...widget.viewModel.availablePetGroups.keys];
    final displayedPets = _selectedGroup == 'Semua'
        ? widget.viewModel.availablePetGroups.values.expand((e) => e).toList()
        : (widget.viewModel.availablePetGroups[_selectedGroup] ??
              const <String>[]);
    return RefreshIndicator(
      onRefresh: widget.viewModel.loadGuides,
      child: ListView(
        key: const PageStorageKey('home-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.pets, color: colors.onPrimary, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat datang di',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text('PetCare', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              NotificationHistoryButton(
                key: const Key('home-notification-history'),
                viewModel: widget.notificationViewModel,
                onPressed: widget.onOpenNotificationHistory,
              ),
              const SizedBox(width: 6),
              IconButton(
                key: const Key('home-open-profile'),
                tooltip: 'Buka profil akun',
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  widget.onOpenProfile();
                },
                padding: const EdgeInsets.all(4),
                icon: ClipOval(
                  child: const WikimediaPetPhoto(
                    petType: 'Kucing',
                    width: 40,
                    height: 40,
                    showCredit: false,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('home-search'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Cari panduan perawatan',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: IconButton(
                      tooltip: 'Cari panduan',
                      onPressed: _search,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              SizedBox(
                width: 48,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: widget.viewModel.browse,
                  child: const Tooltip(
                    message: 'Jelajahi semua panduan',
                    child: Icon(Icons.tune_rounded, size: 20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Kelompok hewan', style: theme.textTheme.titleSmall),
              TextButton.icon(
                onPressed: () => widget.viewModel.browse(favoritesOnly: true),
                icon: const Icon(Icons.bookmark_rounded, size: 16),
                label: Text('Favorit (${widget.viewModel.bookmarkCount})'),
              ),
              TextButton(
                onPressed: () => widget.viewModel.browse(),
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          const SizedBox(height: 5),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final group in groups) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(group),
                      selected: _selectedGroup == group,
                      onSelected: (selected) {
                        setState(() {
                          _selectedGroup = selected ? group : 'Semua';
                        });
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pilihan hewan (${displayedPets.length})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < displayedPets.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  PetCategoryChip(
                    label: displayedPets[i],
                    isSelected: displayedPets[i] == featured.petType,
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      widget.viewModel.browse(
                        pet: displayedPets[i],
                        group: _selectedGroup,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 23),
          _ScheduleShortcut(
            viewModel: widget.scheduleViewModel,
            onTap: widget.onScheduleSelected,
          ),
          if (widget.onOpenCommunity case final openCommunity?) ...[
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: ListTile(
                key: const Key('home-community-shortcut'),
                onTap: openCommunity,
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.people_outline),
                ),
                title: const Text('Komunitas'),
                subtitle: const Text('Tanya dan berbagi soal hewan'),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ],
          const SizedBox(height: 23),
          Text('Panduan pilihan', style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          GuideCard(
            guide: featured,
            featured: true,
            isBookmarked: widget.viewModel.isBookmarked(featured.id),
            onToggleBookmark: () =>
                widget.viewModel.toggleBookmark(featured.id),
            onTap: () => widget.onGuideSelected(featured),
          ),
          const SizedBox(height: 17),
          Text('Perawatan sehari-hari', style: theme.textTheme.titleSmall),
          const SizedBox(height: 13),
          for (var i = 0; i < otherPopular.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            GuideCard(
              guide: otherPopular[i],
              isBookmarked: widget.viewModel.isBookmarked(otherPopular[i].id),
              onToggleBookmark: () =>
                  widget.viewModel.toggleBookmark(otherPopular[i].id),
              onTap: () => widget.onGuideSelected(otherPopular[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleShortcut extends StatelessWidget {
  const _ScheduleShortcut({required this.viewModel, required this.onTap});
  final ScheduleViewModel viewModel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final next = viewModel.nextSchedule;
      return Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('home-schedule-shortcut'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.calendar_today_outlined,
                    size: 21,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jadwal perawatan',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        next == null
                            ? 'Atur rutinitas teman kesayanganmu'
                            : '${next.petName} · ${scheduleDate(next.scheduledAt)}, ${scheduleTime(next.scheduledAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward,
                  size: 20,
                  color: colors.onPrimaryContainer,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
