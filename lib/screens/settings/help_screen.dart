import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_radius.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../widgets/document_section.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _guides = [
    (
      icon: Icons.dashboard_outlined,
      title: 'Dashboard',
      description:
          'Menampilkan ringkasan kondisi sistem, jumlah indikasi pelanggaran, '
          'tren tujuh hari terakhir, status kamera, dan aktivitas terbaru.',
    ),
    (
      icon: Icons.videocam_outlined,
      title: 'Live Monitoring',
      description:
          'Pilih kamera untuk melihat simulasi deteksi. Area kuning adalah ROI '
          'jalur busway, sedangkan kotak hijau dan merah menandakan kendaraan '
          'yang terdeteksi.',
    ),
    (
      icon: Icons.description_outlined,
      title: 'Data Pelanggaran',
      description:
          'Cari dan filter data berdasarkan jenis kendaraan atau status. Buka '
          'detail untuk memverifikasi atau menandai data tidak valid.',
    ),
    (
      icon: Icons.bar_chart_rounded,
      title: 'Statistik',
      description:
          'Analisis tren harian, mingguan, dan bulanan serta komposisi jenis '
          'kendaraan yang terdeteksi.',
    ),
    (
      icon: Icons.person_outline_rounded,
      title: 'Profil & Pengaturan',
      description:
          'Kelola informasi akun, keamanan password, preferensi notifikasi, '
          'serta akses ke informasi aplikasi dan kebijakan.',
    ),
  ];

  static const _faqs = [
    (
      question: 'Mengapa hasil deteksi tidak selalu akurat?',
      answer:
          'Hasil deteksi merupakan indikasi awal dari model computer vision. '
          'Setiap data wajib diverifikasi oleh petugas sebelum dinyatakan valid.',
    ),
    (
      question: 'Apakah aplikasi menggunakan kamera CCTV secara langsung?',
      answer:
          'Belum. Versi ini menggunakan video simulasi dan dataset deteksi '
          'offline untuk demonstrasi alur kerja aplikasi.',
    ),
    (
      question: 'Bagaimana cara mengubah password?',
      answer:
          'Buka tab Profil, pilih Ubah Password, lalu masukkan password saat '
          'ini dan password baru minimal 8 karakter.',
    ),
    (
      question: 'Lupa password, apa yang harus dilakukan?',
      answer:
          'Pada halaman login, pilih "Lupa password?", masukkan email akun Anda, '
          'lalu ikuti langkah pengaturan ulang password.',
    ),
    (
      question: 'Mengapa video tidak berputar otomatis?',
      answer:
          'Periksa menu Profil > Pengaturan Aplikasi. Pastikan opsi "Putar '
          'otomatis video live" aktif, atau tekan tombol putar pada video.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pusat Bantuan')),
      body: ListView(
        padding: Responsive.pagePadding(context).copyWith(top: 8, bottom: 28),
        children: [
          Text(
            'Panduan Penggunaan',
            style: AppTypography.title.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Pelajari cara menggunakan setiap fitur aplikasi.',
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: 12),
          for (final guide in _guides)
            DocumentSection(
              icon: guide.icon,
              title: guide.title,
              paragraphs: [guide.description],
            ),
          const SizedBox(height: 10),
          Text(
            'Pertanyaan Umum (FAQ)',
            style: AppTypography.title.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 10),
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.lgAll,
              side: const BorderSide(color: AppColors.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < _faqs.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      iconColor: AppColors.blue,
                      collapsedIconColor: AppColors.textMuted,
                      title: Text(
                        _faqs[i].question,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _faqs[i].answer,
                            style: AppTypography.bodyMuted.copyWith(
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: AppRadius.lgAll,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.blue,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Butuh bantuan lain?',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Hubungi administrator sistem melalui '
                        '${AppStrings.supportEmail}.',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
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
    );
  }
}
