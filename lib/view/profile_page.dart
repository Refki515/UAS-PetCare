import 'package:flutter/material.dart';

import '../model/user_account.dart';
import '../viewmodel/auth_viewmodel.dart';
import '../viewmodel/guide_viewmodel.dart';
import '../viewmodel/schedule_viewmodel.dart';
import 'about_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.authViewModel,
    required this.guideViewModel,
    required this.scheduleViewModel,
    this.onOpenPetProfiles,
  });

  final AuthViewModel authViewModel;
  final GuideViewModel guideViewModel;
  final ScheduleViewModel scheduleViewModel;
  final VoidCallback? onOpenPetProfiles;

  Future<void> _openEditProfile(BuildContext context, UserAccount user) async {
    final nameController = TextEditingController(text: user.name);
    final bioController = TextEditingController(text: user.bio);
    final petTypes = {
      ...guideViewModel.allPets,
      if (user.favoritePet.isNotEmpty) user.favoritePet,
    }.toList();
    String? selectedPet = user.favoritePet.isEmpty ? null : user.favoritePet;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Profil'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedPet,
                  decoration: const InputDecoration(labelText: 'Hewan Utama'),
                  items: petTypes
                      .map(
                        (pet) => DropdownMenuItem(value: pet, child: Text(pet)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedPet = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bioController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Bio Singkat'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final ok = await authViewModel.updateProfile(
        name: nameController.text,
        favoritePet: selectedPet ?? '',
        bio: bioController.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Profil berhasil diperbarui.'
                  : authViewModel.errorMessage ?? 'Profil gagal diperbarui.',
            ),
          ),
        );
      }
    }
    nameController.dispose();
    bioController.dispose();
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk mengakses aplikasi PetCare.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await authViewModel.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final aboutTile = Card(
      child: ListTile(
        key: const Key('profile-open-about'),
        leading: Icon(Icons.info_outline, color: colors.onPrimaryContainer),
        title: const Text('Tentang PetCare'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(
          context,
        ).push<void>(MaterialPageRoute(builder: (_) => const AboutPage())),
      ),
    );
    final openPets = onOpenPetProfiles;
    final petProfilesTile = openPets == null
        ? null
        : Card(
            child: ListTile(
              key: const Key('open-pet-profiles'),
              leading: Icon(Icons.pets, color: colors.onPrimaryContainer),
              title: const Text('Profil Hewan'),
              subtitle: const Text('Kelola hewan untuk jadwal perawatan'),
              trailing: const Icon(Icons.chevron_right),
              onTap: openPets,
            ),
          );
    return ListenableBuilder(
      listenable: Listenable.merge([
        authViewModel,
        guideViewModel,
        scheduleViewModel,
      ]),
      builder: (context, _) {
        final user = authViewModel.currentUser;
        if (user == null) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              const Text('Masuk untuk melihat profil.'),
              const SizedBox(height: 16),
              if (petProfilesTile != null) petProfilesTile,
              aboutTile,
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Profil', style: theme.textTheme.headlineSmall),
                ),
                TextButton.icon(
                  onPressed: () => _openEditProfile(context, user),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: colors.primaryContainer,
                        child: Text(
                          user.initials,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.name, style: theme.textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              user.email,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: user.isAdmin
                                    ? colors.primaryContainer
                                    : colors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: user.isAdmin
                                      ? colors.primary
                                      : colors.outlineVariant,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    user.isAdmin
                                        ? Icons.verified_user_rounded
                                        : Icons.pets_rounded,
                                    size: 14,
                                    color: user.isAdmin
                                        ? colors.onPrimaryContainer
                                        : colors.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    user.role.label,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: user.isAdmin
                                          ? colors.onPrimaryContainer
                                          : colors.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (user.bio.isNotEmpty || user.favoritePet.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    if (user.favoritePet.isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.favorite_outline,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Hewan utama: ${user.favoritePet}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    if (user.bio.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          user.bio,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Favorit',
                    value: '${guideViewModel.bookmarkCount}',
                    icon: Icons.bookmark_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Mendatang',
                    value: '${scheduleViewModel.pendingCount}',
                    icon: Icons.schedule_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    label: 'Selesai',
                    value: '${scheduleViewModel.completedCount}',
                    icon: Icons.check_circle_outline_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hak Akses Peran', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 10),
                  _PermissionRow(
                    allowed: true,
                    text: 'Membaca 45+ panduan & simpan bookmark favorit',
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    allowed: true,
                    text: 'Mengelola jadwal perawatan & notifikasi alarm HP',
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    allowed: user.isAdmin,
                    text: 'Menambah & menghapus panduan perawatan resmi',
                  ),
                ],
              ),
            ),
            if (petProfilesTile != null) ...[
              const SizedBox(height: 16),
              petProfilesTile,
            ],
            const SizedBox(height: 10),
            aboutTile,
            const SizedBox(height: 20),
            OutlinedButton.icon(
              key: const Key('profile-logout'),
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar dari Akun'),
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: colors.primary),
          const SizedBox(height: 6),
          Text(value, style: theme.textTheme.titleMedium),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({required this.allowed, required this.text});
  final bool allowed;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Icon(
          allowed ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
          size: 18,
          color: allowed ? const Color(0xFF2E7D32) : colors.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: allowed ? colors.onSurface : colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
