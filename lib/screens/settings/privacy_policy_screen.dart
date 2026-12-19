import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../widgets/document_section.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kebijakan Privasi')),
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
            icon: Icons.privacy_tip_outlined,
            title: 'Pendahuluan',
            paragraphs: [
              'Kebijakan privasi ini menjelaskan bagaimana ${AppStrings.appName} '
                  'memperlakukan informasi yang digunakan saat Anda mengakses '
                  'aplikasi. Dengan menggunakan aplikasi, Anda menyetujui '
                  'ketentuan dalam kebijakan ini.',
            ],
          ),
          const DocumentSection(
            icon: Icons.storage_outlined,
            title: 'Data yang Disimpan',
            paragraphs: [
              'Aplikasi versi simulasi ini menyimpan data berikut secara lokal '
                  'di perangkat Anda:',
            ],
            bullets: [
              'Nama dan alamat email akun petugas.',
              'Preferensi aplikasi seperti pengaturan notifikasi dan video.',
              'Sesi login apabila opsi "Ingat saya" diaktifkan.',
              'Data verifikasi pelanggaran selama sesi aplikasi berjalan.',
            ],
          ),
          const DocumentSection(
            icon: Icons.lock_outline_rounded,
            title: 'Keamanan Data',
            paragraphs: [
              'Data disimpan menggunakan penyimpanan lokal perangkat dan tidak '
                  'dikirimkan ke server eksternal pada mode simulasi. Password '
                  'yang Anda atur hanya digunakan untuk validasi login lokal.',
            ],
          ),
          const DocumentSection(
            icon: Icons.share_outlined,
            title: 'Berbagi Data',
            paragraphs: [
              'Aplikasi tidak menjual, menyewakan, atau membagikan data pengguna '
                  'kepada pihak ketiga. Data hanya dapat diakses oleh petugas '
                  'yang menggunakan perangkat tersebut.',
            ],
          ),
          const DocumentSection(
            icon: Icons.manage_accounts_outlined,
            title: 'Hak Pengguna',
            paragraphs: [
              'Anda dapat memperbarui nama dan email melalui menu Edit Profil, '
                  'mengubah preferensi di Pengaturan Aplikasi, serta menghapus '
                  'sesi login dengan menekan tombol Keluar.',
            ],
          ),
          const DocumentSection(
            icon: Icons.mail_outline_rounded,
            title: 'Kontak',
            paragraphs: [
              'Pertanyaan terkait kebijakan privasi dapat disampaikan kepada '
                  'pengembang melalui ${AppStrings.supportEmail}.',
            ],
          ),
        ],
      ),
    );
  }
}
