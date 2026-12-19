import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../providers/app_provider.dart';
import '../../services/service_exception.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/state_views.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await context.read<AppProvider>().changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Password berhasil diubah.')),
        );
      Navigator.of(context).pop();
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Gagal mengubah password. Coba lagi.';
      });
    }
  }

  Future<void> _showForgotPasswordHint() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.support_agent_rounded, color: AppColors.blue),
        title: const Text('Lupa Password Saat Ini'),
        content: const Text(
          'Jika Anda tidak mengetahui password saat ini, keluar dari akun lalu '
          'gunakan opsi "Lupa password?" di halaman login untuk mengatur ulang '
          'password.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ke Halaman Login'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final app = context.read<AppProvider>();
    await app.logout();
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  Widget _visibilityButton({
    required bool obscured,
    required VoidCallback onTap,
  }) {
    return IconButton(
      tooltip: obscured ? 'Tampilkan password' : 'Sembunyikan password',
      icon: Icon(
        obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: 20,
      ),
      onPressed: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Password')),
      body: ListView(
        padding: Responsive.pagePadding(context).copyWith(top: 8, bottom: 28),
        children: [
          AppCard(
            padding: const EdgeInsets.all(14),
            color: AppColors.blueSoft,
            borderColor: AppColors.blue.withValues(alpha: 0.16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  color: AppColors.blue,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Gunakan minimal 8 karakter. Password baru harus berbeda '
                    'dari password saat ini.',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.navy,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Keamanan Akun', style: AppTypography.title),
                  const SizedBox(height: 4),
                  Text(
                    'Masukkan password saat ini untuk mengonfirmasi perubahan.',
                    style: AppTypography.bodyMuted,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    InlineErrorBanner(
                      message: _error!,
                      onDismiss: () => setState(() => _error = null),
                    ),
                  ],
                  const SizedBox(height: 18),
                  AppTextField(
                    label: 'Password Saat Ini',
                    controller: _currentController,
                    hint: 'Masukkan password saat ini',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: _obscureCurrent,
                    textInputAction: TextInputAction.next,
                    validator: (value) =>
                        Validators.required(value, 'Password saat ini'),
                    suffixIcon: _visibilityButton(
                      obscured: _obscureCurrent,
                      onTap: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isSaving ? null : _showForgotPasswordHint,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                      ),
                      child: const Text('Lupa password saat ini?'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    label: 'Password Baru',
                    controller: _newController,
                    hint: 'Minimal 8 karakter',
                    prefixIcon: Icons.lock_reset_rounded,
                    obscureText: _obscureNew,
                    textInputAction: TextInputAction.next,
                    validator: (value) => Validators.newPassword(
                      value,
                      currentPassword: _currentController.text,
                    ),
                    suffixIcon: _visibilityButton(
                      obscured: _obscureNew,
                      onTap: () => setState(() => _obscureNew = !_obscureNew),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Konfirmasi Password Baru',
                    controller: _confirmController,
                    hint: 'Ulangi password baru',
                    prefixIcon: Icons.check_circle_outline_rounded,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    validator: (value) =>
                        Validators.confirmPassword(value, _newController.text),
                    suffixIcon: _visibilityButton(
                      obscured: _obscureConfirm,
                      onTap: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    onFieldSubmitted: (_) => _save(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          AppButton(
            label: 'Simpan Password',
            icon: Icons.check_rounded,
            isLoading: _isSaving,
            onPressed: _isSaving ? null : _save,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Batal',
            variant: AppButtonVariant.secondary,
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
