import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../providers/preferences_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/settings_tile.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Aplikasi')),
      body: ListView(
        padding: Responsive.pagePadding(context).copyWith(top: 8, bottom: 28),
        children: [
          Text('Preferensi', style: AppTypography.title.copyWith(fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            'Sesuaikan tampilan dan perilaku aplikasi.',
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SwitchTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Notifikasi',
                  subtitle:
                      'Tampilkan badge notifikasi belum dibaca di beranda',
                  value: prefs.notificationsEnabled,
                  onChanged: prefs.setNotificationsEnabled,
                ),
                const Divider(height: 1, indent: 64, endIndent: 16),
                _SwitchTile(
                  icon: Icons.play_circle_outline_rounded,
                  title: 'Putar otomatis video live',
                  subtitle:
                      'Video simulasi langsung diputar saat membuka tab Live',
                  value: prefs.autoplayVideo,
                  onChanged: prefs.setAutoplayVideo,
                ),
                const Divider(height: 1, indent: 64, endIndent: 16),
                _SwitchTile(
                  icon: Icons.center_focus_strong_outlined,
                  title: 'Overlay deteksi',
                  subtitle: 'Tampilkan area ROI dan kotak deteksi pada video',
                  value: prefs.showDetectionOverlay,
                  onChanged: prefs.setShowDetectionOverlay,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Perubahan pengaturan langsung diterapkan dan disimpan di '
                    'perangkat ini.',
                    style: AppTypography.labelSmall.copyWith(height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('Informasi', style: AppTypography.title.copyWith(fontSize: 16)),
          const SizedBox(height: 10),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SettingsTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang Aplikasi',
                  subtitle: 'Versi dan deskripsi sistem',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.about),
                ),
                const Divider(height: 1, indent: 64),
                SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Kebijakan Privasi',
                  subtitle: 'Cara data pengguna dikelola',
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.privacyPolicy),
                ),
                const Divider(height: 1, indent: 64),
                SettingsTile(
                  icon: Icons.gavel_outlined,
                  title: 'Syarat & Ketentuan',
                  subtitle: 'Aturan penggunaan aplikasi',
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.terms),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SettingsTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: () => onChanged(!value),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: AppColors.blue,
      ),
    );
  }
}
