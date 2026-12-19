import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/document_section.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang Aplikasi')),
      body: ListView(
        padding: Responsive.pagePadding(context).copyWith(top: 8, bottom: 28),
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  const AppLogo(size: 76),
                  const SizedBox(height: 14),
                  Text(AppStrings.appName, style: AppTypography.headline),
                  const SizedBox(height: 4),
                  Text(AppStrings.tagline, style: AppTypography.bodyMuted),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      AppStrings.appVersionLabel,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const DocumentSection(
            icon: Icons.shield_outlined,
            title: 'Tentang PantauBusway',
            paragraphs: [
              'PantauBusway adalah aplikasi pemantauan indikasi pelanggaran '
                  'jalur busway berbasis computer vision. Sistem menampilkan '
                  'hasil deteksi kendaraan pada jalur busway untuk membantu '
                  'petugas melakukan verifikasi.',
              'Aplikasi ini menggunakan video simulasi dan model YOLO offline '
                  'sebagai sumber data demonstrasi, bukan kamera CCTV aktual.',
            ],
          ),
          const DocumentSection(
            icon: Icons.auto_awesome_outlined,
            title: 'Fitur Utama',
            paragraphs: [],
            bullets: [
              'Dashboard ringkasan kondisi sistem dan aktivitas terbaru.',
              'Live monitoring dengan overlay area ROI dan kotak deteksi.',
              'Daftar data pelanggaran dengan pencarian dan filter.',
              'Verifikasi data pelanggaran beserta bukti snapshot.',
              'Statistik tren dan komposisi jenis kendaraan.',
              'Notifikasi dan pengaturan preferensi aplikasi.',
            ],
          ),
          const DocumentSection(
            icon: Icons.info_outline_rounded,
            title: 'Informasi Aplikasi',
            paragraphs: [],
            bullets: [
              'Versi: ${AppStrings.appVersion} (build ${AppStrings.appBuild})',
              'Mode data: Simulasi lokal / offline',
              'Pengembang: ${AppStrings.developerName}',
              'Kontak: ${AppStrings.supportEmail}',
            ],
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '© ${DateTime.now().year} ${AppStrings.developerName}. '
              'Seluruh hak cipta dilindungi.',
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
