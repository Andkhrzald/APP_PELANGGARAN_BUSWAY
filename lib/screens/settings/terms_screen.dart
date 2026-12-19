import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../widgets/document_section.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Syarat & Ketentuan')),
      body: ListView(
        padding: Responsive.pagePadding(context).copyWith(top: 8, bottom: 28),
        children: [
          Text(
            'Terakhir diperbarui: Januari 2026',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          const DocumentSection(
            icon: Icons.gavel_outlined,
            title: 'Penerimaan Ketentuan',
            paragraphs: [
              'Dengan mengunduh dan menggunakan ${AppStrings.appName}, Anda '
                  'dianggap telah membaca dan menyetujui seluruh syarat dan '
                  'ketentuan yang berlaku.',
            ],
          ),
          const DocumentSection(
            icon: Icons.verified_outlined,
            title: 'Penggunaan Aplikasi',
            paragraphs: [
              'Aplikasi ditujukan untuk membantu petugas memantau indikasi '
                  'pelanggaran jalur busway. Pengguna wajib:',
            ],
            bullets: [
              'Menggunakan aplikasi hanya untuk keperluan pemantauan resmi.',
              'Menjaga kerahasiaan kredensial akun masing-masing.',
              'Melakukan verifikasi manual sebelum menindaklanjuti data.',
              'Tidak menyalahgunakan data atau bukti hasil deteksi.',
            ],
          ),
          const DocumentSection(
            icon: Icons.warning_amber_rounded,
            title: 'Batasan Layanan Simulasi',
            paragraphs: [
              'Versi ini menggunakan video simulasi, model deteksi offline, dan '
                  'data demonstrasi. Hasil deteksi bersifat indikasi awal dan '
                  'tidak dapat dijadikan dasar penetapan sanksi tanpa '
                  'verifikasi petugas.',
            ],
          ),
          const DocumentSection(
            icon: Icons.block_outlined,
            title: 'Batasan Tanggung Jawab',
            paragraphs: [
              'Pengembang tidak bertanggung jawab atas kerugian yang timbul '
                  'akibat penggunaan aplikasi di luar tujuan yang ditetapkan, '
                  'termasuk penggunaan data simulasi sebagai bukti pelanggaran '
                  'yang sah.',
            ],
          ),
          const DocumentSection(
            icon: Icons.update_outlined,
            title: 'Perubahan Ketentuan',
            paragraphs: [
              'Ketentuan ini dapat diperbarui seiring pengembangan aplikasi. '
                  'Perubahan akan tercermin pada halaman ini beserta tanggal '
                  'pembaruan terakhir.',
            ],
          ),
          const DocumentSection(
            icon: Icons.mail_outline_rounded,
            title: 'Kontak',
            paragraphs: [
              'Untuk pertanyaan mengenai syarat dan ketentuan, hubungi '
                  '${AppStrings.supportEmail}.',
            ],
          ),
        ],
      ),
    );
  }
}
