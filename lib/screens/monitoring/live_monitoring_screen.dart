import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_radius.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../models/camera_status_model.dart';
import '../../models/simulation_model.dart';
import '../../providers/monitoring_provider.dart';
import '../../providers/preferences_provider.dart';
import '../../providers/roi_provider.dart';
import '../../providers/violation_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/page_header.dart';
import '../../widgets/simulation_video_feed.dart';
import '../../widgets/state_views.dart';

class LiveMonitoringScreen extends StatefulWidget {
  const LiveMonitoringScreen({super.key, this.active = true});

  final bool active;

  @override
  State<LiveMonitoringScreen> createState() => _LiveMonitoringScreenState();
}

class _LiveMonitoringScreenState extends State<LiveMonitoringScreen> {
  late final MonitoringProvider _monitoring;
  String? _editingCameraId;
  List<SimulationPoint> _draftRoi = const [];
  int? _selectedVertex;

  bool get _isEditing => _editingCameraId != null;

  @override
  void initState() {
    super.initState();
    _monitoring = context.read<MonitoringProvider>();
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _monitoring.start());
    }
  }

  @override
  void didUpdateWidget(covariant LiveMonitoringScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.active) _monitoring.start();
      });
    } else {
      _monitoring.stop();
    }
  }

  @override
  void dispose() {
    _monitoring.stop();
    super.dispose();
  }

  Future<void> _openViolation(String id) async {
    final violation = await context.read<ViolationProvider>().findById(id);
    if (!mounted || violation == null) return;
    await Navigator.of(context)
        .pushNamed(AppRoutes.violationDetail, arguments: violation);
  }

  void _startRoiEdit(SimulationCamera feed) {
    final roi = context.read<RoiProvider>().roiFor(feed);
    setState(() {
      _editingCameraId = feed.id;
      _draftRoi = List<SimulationPoint>.of(roi);
      _selectedVertex = null;
    });
  }

  void _stopRoiEdit() {
    setState(() {
      _editingCameraId = null;
      _draftRoi = const [];
      _selectedVertex = null;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveRoi(SimulationCamera feed) async {
    final roi = _draftRoi;
    if (!isValidRoi(roi)) {
      _showMessage(
        'ROI tidak valid. Pastikan minimal 3 titik dan area tidak nol.',
      );
      return;
    }
    try {
      await context.read<RoiProvider>().saveRoi(feed.id, roi);
    } catch (_) {
      if (!mounted) return;
      _showMessage('ROI gagal disimpan. Silakan coba lagi.');
      return;
    }
    if (!mounted) return;
    _stopRoiEdit();
    _showMessage('ROI ${feed.name} berhasil disimpan.');
  }

  void _resetDraftRoi(SimulationCamera feed) {
    setState(() {
      _draftRoi = List<SimulationPoint>.of(feed.roi);
      _selectedVertex = null;
    });
  }

  void _deleteSelectedVertex() {
    final index = _selectedVertex;
    if (index == null ||
        index < 0 ||
        index >= _draftRoi.length ||
        _draftRoi.length <= 3) {
      return;
    }
    final next = List<SimulationPoint>.of(_draftRoi)..removeAt(index);
    setState(() {
      _draftRoi = next;
      _selectedVertex = null;
    });
  }

  void _updateDraftRoi(List<SimulationPoint> roi) {
    setState(() {
      _draftRoi = roi;
      final selected = _selectedVertex;
      if (selected != null && selected >= roi.length) {
        _selectedVertex = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MonitoringProvider>();
    final prefs = context.watch<PreferencesProvider>();
    final roiProvider = context.watch<RoiProvider>();
    final feed = provider.selectedFeed;
    final editing = feed != null && _editingCameraId == feed.id;
    final effectiveRoi = feed == null
        ? const <SimulationPoint>[]
        : editing
        ? _draftRoi
        : roiProvider.roiFor(feed);
    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.blue,
        onRefresh: provider.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: Responsive.pagePadding(context),
          children: [
            PageHeader(
              title: 'Live Monitoring',
              subtitle: 'Simulasi YOLOv8 • Video demo',
              trailing: _ModePill(
                online: feed != null,
                loading: provider.isLoading,
              ),
            ),
            const SizedBox(height: 18),
            if (provider.cameras.isNotEmpty) ...[
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: provider.cameras.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final camera = provider.cameras[index];
                    return _CameraChip(
                      camera: camera,
                      selected: camera.id == provider.selectedCameraId,
                      onTap: _isEditing
                          ? null
                          : () => provider.selectCamera(camera.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (provider.error != null && feed == null)
              SizedBox(
                height: 340,
                child: AppErrorView(
                  message: provider.error!,
                  onRetry: provider.refresh,
                ),
              )
            else if (feed == null)
              const _PreviewSkeleton()
            else ...[
              if (editing) ...[
                _RoiEditorPanel(
                  cameraName: feed.name,
                  pointCount: effectiveRoi.length,
                  canDeleteVertex:
                      _selectedVertex != null && effectiveRoi.length > 3,
                  onResetDefault: () => _resetDraftRoi(feed),
                  onDeleteVertex: _deleteSelectedVertex,
                  onCancel: _stopRoiEdit,
                  onSave: () => _saveRoi(feed),
                ),
                const SizedBox(height: 12),
              ] else ...[
                _RoiToolbar(onEdit: () => _startRoiEdit(feed)),
                const SizedBox(height: 12),
              ],
              SimulationVideoFeed(
                camera: feed,
                roi: effectiveRoi,
                active: widget.active,
                autoplay: prefs.autoplayVideo,
                showOverlay: prefs.showDetectionOverlay,
                editingRoi: editing,
                selectedVertex: _selectedVertex,
                onSelectedVertexChanged: (index) =>
                    setState(() => _selectedVertex = index),
                onRoiChanged: _updateDraftRoi,
                onOpenViolation: _openViolation,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({required this.online, required this.loading});

  final bool online;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final color = loading
        ? AppColors.warning
        : online
        ? AppColors.blue
        : AppColors.danger;
    final label = loading
        ? 'Memuat'
        : online
        ? 'Simulasi'
        : 'Offline';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraChip extends StatelessWidget {
  const _CameraChip({
    required this.camera,
    required this.selected,
    required this.onTap,
  });

  final CameraStatusModel camera;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = camera.isOnline ? AppColors.success : AppColors.danger;
    return Opacity(
      opacity: onTap == null ? 0.55 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.navy : AppColors.outline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                camera.name.replaceFirst('Kamera ', ''),
                style: AppTypography.labelSmall.copyWith(
                  color: selected ? Colors.white : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewSkeleton extends StatelessWidget {
  const _PreviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AspectRatio(
          aspectRatio: 16 / 9,
          child: SkeletonBox(height: double.infinity, radius: 16),
        ),
        const SizedBox(height: 16),
        Row(
          children: List.generate(
            4,
            (index) => Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == 3 ? 0 : 8),
                child: const SkeletonBox(height: 78, radius: 12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const SkeletonBox(height: 70, radius: 14),
      ],
    );
  }
}

class _RoiToolbar extends StatelessWidget {
  const _RoiToolbar({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.touch_app_outlined,
          size: 14,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Ketuk video untuk menjeda atau melanjutkan pemutaran.',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton.icon(
          onPressed: onEdit,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.blue,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: const Icon(Icons.crop_free_rounded, size: 16),
          label: Text(
            'Atur ROI',
            style: AppTypography.caption.copyWith(
              color: AppColors.blue,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _RoiEditorPanel extends StatelessWidget {
  const _RoiEditorPanel({
    required this.cameraName,
    required this.pointCount,
    required this.canDeleteVertex,
    required this.onResetDefault,
    required this.onDeleteVertex,
    required this.onCancel,
    required this.onSave,
  });

  final String cameraName;
  final int pointCount;
  final bool canDeleteVertex;
  final VoidCallback onResetDefault;
  final VoidCallback onDeleteVertex;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mode Atur ROI • $cameraName',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Geser titik kuning untuk mengubah area, geser di dalam '
                      'area untuk memindahkan seluruh ROI, atau ketuk garis '
                      'untuk menambah titik ($pointCount titik).',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onResetDefault,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: Text(
                    'Reset default',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: canDeleteVertex ? onDeleteVertex : null,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: Text(
                    'Hapus titik',
                    style: AppTypography.labelSmall.copyWith(
                      color: canDeleteVertex
                          ? AppColors.danger
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Batal',
                  variant: AppButtonVariant.secondary,
                  height: 42,
                  onPressed: onCancel,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton(
                  label: 'Simpan ROI',
                  icon: Icons.check_rounded,
                  height: 42,
                  onPressed: onSave,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
