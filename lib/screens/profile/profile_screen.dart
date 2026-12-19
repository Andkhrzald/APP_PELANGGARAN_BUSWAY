import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_radius.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../models/user_model.dart';
import '../../providers/app_provider.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/page_header.dart';
import '../../widgets/section_header.dart';
import '../../widgets/settings_tile.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.user;
    return SafeArea(
      child: ListView(
        padding: Responsive.pagePadding(context),
        children: [
          const PageHeader(
            title: 'Profil',
            subtitle: 'Kelola akun dan preferensi aplikasi',
          ),
          const SizedBox(height: 18),
          if (user == null)
            const AppCard(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('Data pengguna tidak tersedia.')),
              ),
            )
          else ...[
            _ProfileHeader(user: user),
            const SizedBox(height: 22),
            const SectionHeader(
              title: 'Akun',
              subtitle: 'Informasi dan keamanan akun',
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingsTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profil',
                    subtitle: 'Perbarui nama dan email',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.editProfile),
                  ),
                  const Divider(height: 1, indent: 64, endIndent: 16),
                  SettingsTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Ubah Password',
                    subtitle: 'Ganti kata sandi akun',
                    onTap: () =>
                        Navigator.of(context)
                            .pushNamed(AppRoutes.changePassword),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader(
              title: 'Aplikasi',
              subtitle: 'Preferensi, informasi, dan dukungan',
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingsTile(
                    icon: Icons.tune_rounded,
                    title: 'Pengaturan Aplikasi',
                    subtitle: 'Notifikasi, video, dan overlay deteksi',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.settings),
                  ),
                  const Divider(height: 1, indent: 64, endIndent: 16),
                  SettingsTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang Aplikasi',
                    subtitle: 'Versi dan deskripsi sistem',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.about),
                  ),
                  const Divider(height: 1, indent: 64, endIndent: 16),
                  SettingsTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Pusat Bantuan',
                    subtitle: 'Panduan penggunaan dan FAQ',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.help),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionHeader(
              title: 'Legal',
              subtitle: 'Kebijakan dan ketentuan layanan',
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SettingsTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Kebijakan Privasi',
                    subtitle: 'Cara data pengguna dikelola',
                    onTap: () =>
                        Navigator.of(context)
                            .pushNamed(AppRoutes.privacyPolicy),
                  ),
                  const Divider(height: 1, indent: 64, endIndent: 16),
                  SettingsTile(
                    icon: Icons.gavel_outlined,
                    title: 'Syarat & Ketentuan',
                    subtitle: 'Aturan penggunaan aplikasi',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.terms),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            AppCard(
              color: AppColors.dangerSoft,
              borderColor: AppColors.danger.withValues(alpha: 0.2),
              padding: EdgeInsets.zero,
              child: SettingsTile(
                icon: Icons.logout_rounded,
                title: 'Keluar',
                subtitle: 'Akhiri sesi petugas saat ini',
                color: AppColors.danger,
                onTap: () => _confirmLogout(context),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  const AppLogo(size: 38),
                  const SizedBox(height: 8),
                  Text(
                    '${AppStrings.appName} • ${AppStrings.appVersionLabel}',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Mode simulasi • Data lokal',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
        title: Text('Keluar dari aplikasi?', style: AppTypography.title),
        content: Text(
          'Sesi petugas akan diakhiri dan Anda perlu login kembali.',
          style: AppTypography.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final app = context.read<AppProvider>();
    await app.logout();
    if (!context.mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navy, AppColors.navyDark],
        ),
        borderRadius: AppRadius.lgAll,
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              AppAvatar(
                initials: user.initials,
                size: 58,
                backgroundColor: Colors.white.withValues(alpha: 0.14),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(
                        color: Colors.white,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        user.role,
                        style: AppTypography.labelSmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.badge_outlined, size: 14, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                'ID Petugas',
                style: AppTypography.labelSmall.copyWith(
                  color: Colors.white.withValues(alpha: 0.65),
                ),
              ),
              const Spacer(),
              Text(
                user.id,
                style: AppTypography.labelSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
