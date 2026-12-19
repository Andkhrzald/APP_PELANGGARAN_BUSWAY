import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/theme/app_typography.dart';
import '../models/simulation_model.dart';
import 'app_card.dart';
import 'roi_editor_layer.dart';

class SimulationVideoFeed extends StatefulWidget {
  const SimulationVideoFeed({
    super.key,
    required this.camera,
    this.roi,
    this.active = true,
    this.autoplay = true,
    this.showOverlay = true,
    this.editingRoi = false,
    this.onRoiChanged,
    this.selectedVertex,
    this.onSelectedVertexChanged,
    this.onOpenViolation,
  });

  final SimulationCamera camera;
  final List<SimulationPoint>? roi;
  final bool active;
  final bool autoplay;
  final bool showOverlay;
  final bool editingRoi;
  final ValueChanged<List<SimulationPoint>>? onRoiChanged;
  final int? selectedVertex;
  final ValueChanged<int?>? onSelectedVertexChanged;
  final ValueChanged<String>? onOpenViolation;

  @override
  State<SimulationVideoFeed> createState() => _SimulationVideoFeedState();
}

class _SimulationVideoFeedState extends State<SimulationVideoFeed> {
  VideoPlayerController? _controller;
  String? _error;
  bool _ready = false;
  bool _resumeAfterEdit = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void didUpdateWidget(covariant SimulationVideoFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.camera.id != widget.camera.id) {
      _resumeAfterEdit = false;
      _initialize();
      return;
    }
    final controller = _controller;
    if (controller == null || !_ready) return;
    if (oldWidget.editingRoi != widget.editingRoi) {
      if (widget.editingRoi) {
        _resumeAfterEdit = controller.value.isPlaying;
        unawaited(controller.pause().catchError((_) {}));
      } else {
        final shouldResume =
            _resumeAfterEdit && widget.active && widget.autoplay;
        _resumeAfterEdit = false;
        if (shouldResume) {
          unawaited(controller.play().catchError((_) {}));
        }
      }
    }
    if (oldWidget.active != widget.active ||
        oldWidget.autoplay != widget.autoplay) {
      if (widget.active && widget.autoplay && !widget.editingRoi) {
        unawaited(controller.play().catchError((_) {}));
      } else {
        unawaited(controller.pause().catchError((_) {}));
      }
    }
  }

  void _togglePlayback(VideoPlayerController controller) {
    if (controller.value.isPlaying) {
      unawaited(controller.pause().catchError((_) {}));
    } else {
      unawaited(controller.play().catchError((_) {}));
    }
  }

  Future<void> _initialize() async {
    final generation = ++_generation;
    final previous = _controller;
    _controller = null;
    _ready = false;
    _error = null;
    if (mounted) setState(() {});
    await previous?.dispose();

    final controller = VideoPlayerController.asset(widget.camera.videoAsset);
    try {
      await Future<void>(() async {
        await controller.initialize();
        await controller.setLooping(true);
        await controller.setVolume(0);
      }).timeout(const Duration(seconds: 8));
      if (!mounted || generation != _generation) {
        unawaited(controller.dispose().catchError((_) {}));
        return;
      }
      _controller = controller;
      _ready = true;
      setState(() {});
      if (widget.active && widget.autoplay && !widget.editingRoi) {
        unawaited(controller.play().catchError((_) {}));
      }
    } catch (_) {
      unawaited(controller.dispose().catchError((_) {}));
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = 'Video simulasi tidak dapat diputar.';
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_error != null) {
      return _VideoError(message: _error!, cameraName: widget.camera.name);
    }
    if (controller == null || !_ready) {
      return _VideoLoading(camera: widget.camera);
    }

    final effectiveRoi = widget.roi ?? widget.camera.roi;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final position = value.position.inMilliseconds;
        final boxes = widget.camera.boxesAt(position, effectiveRoi);
        final violations = boxes
            .where((box) => box.violation)
            .toList(growable: false);
        final activeViolation = violations.firstOrNull;
        final motorcycles = boxes.where((box) => box.isMotorcycle).length;
        final fourWheelers = boxes.where((box) => box.isFourWheeler).length;
        final buses = boxes.where((box) => box.isBus).length;
        final busesInRoi = boxes.where((box) => box.isBus && box.inRoi).length;
        final showOverlay = widget.showOverlay || widget.editingRoi;
        final editorRoi = widget.camera.hasDisplayCrop
            ? effectiveRoi
                  .map(widget.camera.toViewPoint)
                  .toList(growable: false)
            : effectiveRoi;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: AppRadius.lgAll,
              child: AspectRatio(
                aspectRatio: widget.camera.displayAspectRatio,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.editingRoi
                      ? null
                      : () => _togglePlayback(controller),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: Colors.black,
                        child: widget.camera.hasDisplayCrop
                            ? ClipRect(
                                child: FittedBox(
                                  fit: BoxFit.fitWidth,
                                  alignment: Alignment(
                                    0,
                                    widget.camera.displayVerticalAlignment,
                                  ),
                                  clipBehavior: Clip.hardEdge,
                                  child: SizedBox(
                                    width: widget.camera.width.toDouble(),
                                    height: widget.camera.height.toDouble(),
                                    child: VideoPlayer(controller),
                                  ),
                                ),
                              )
                            : VideoPlayer(controller),
                      ),
                      if (showOverlay)
                        CustomPaint(
                          painter: _SimulationOverlayPainter(
                            boxes: boxes,
                            roi: effectiveRoi,
                            viewTop: widget.camera.displayCropTop,
                            viewHeight: widget.camera.displayCropHeight,
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x55000000),
                              Color(0x00000000),
                              Color(0x99000000),
                            ],
                            stops: [0, 0.45, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: widget.editingRoi
                            ? const _FeedBadge(
                                label: 'ATUR ROI',
                                color: AppColors.navy,
                              )
                            : const _FeedBadge(
                                label: 'SIMULASI',
                                color: AppColors.blue,
                              ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: _FeedBadge(
                          label: 'YOLOv8',
                          color: Colors.black.withValues(alpha: 0.55),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 10,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.camera.name,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${_formatDuration(position)} / '
                              '${_formatDuration(widget.camera.durationMs)}',
                              style: AppTypography.labelSmall.copyWith(
                                color: Colors.white.withValues(alpha: 0.86),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!value.isPlaying && !widget.editingRoi)
                        Center(
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                        ),
                      if (widget.editingRoi)
                        Positioned.fill(
                          child: RoiEditorLayer(
                            roi: editorRoi,
                            selectedIndex: widget.selectedVertex,
                            onSelectedIndexChanged:
                                widget.onSelectedVertexChanged,
                            onChanged: (nextRoi) {
                              final sourceRoi = widget.camera.hasDisplayCrop
                                  ? nextRoi
                                        .map(widget.camera.toSourcePoint)
                                        .toList(growable: false)
                                  : nextRoi;
                              widget.onRoiChanged?.call(sourceRoi);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (activeViolation != null) ...[
              const SizedBox(height: 12),
              _ViolationAlert(
                vehicle: activeViolation,
                count: violations.length,
                onOpen: activeViolation.eventId == null
                    ? null
                    : () => widget.onOpenViolation?.call(
                        activeViolation.eventId!,
                      ),
              ),
            ],
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 8.0;
                final columns = constraints.maxWidth >= 430 ? 5 : 3;
                final itemWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: _MiniMetric(
                        label: 'Terdeteksi',
                        value: '${boxes.length}',
                        icon: Icons.center_focus_strong_rounded,
                        color: AppColors.blue,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _MiniMetric(
                        label: 'Motor',
                        value: '$motorcycles',
                        icon: Icons.two_wheeler_rounded,
                        color: AppColors.blueDark,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _MiniMetric(
                        label: 'Roda 4',
                        value: '$fourWheelers',
                        icon: Icons.directions_car_rounded,
                        color: AppColors.success,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _MiniMetric(
                        label: 'Bus',
                        value: '$buses',
                        icon: Icons.directions_bus_rounded,
                        color: AppColors.warning,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _MiniMetric(
                        label: 'Indikasi',
                        value: '${violations.length}',
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                );
              },
            ),
            if (busesInRoi > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.directions_bus_rounded,
                      size: 18,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$busesInRoi bus berada di area ROI dan tidak dihitung '
                        'sebagai indikasi pelanggaran.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: AppColors.blueSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.memory_rounded,
                      size: 18,
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Deteksi YOLOv8 offline',
                          style: AppTypography.label.copyWith(
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Video ini adalah rekaman simulasi, bukan CCTV aktual. '
                          'Bounding box berasal dari hasil YOLOv8 yang sudah '
                          'dihitung sebelumnya.',
                          style: AppTypography.labelSmall.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'ROI jalur busway ditandai area kuning transparan. Kotak kuning '
              'berlabel BUS adalah bus yang sah di lajur busway dan tidak '
              'dihitung sebagai pelanggaran. Kotak hijau adalah kendaraan '
              'terdeteksi, sedangkan kotak merah menandai indikasi pelanggaran '
              'kendaraan non-bus di dalam ROI.',
              style: AppTypography.labelSmall.copyWith(
                height: 1.5,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  String _formatDuration(int milliseconds) {
    final totalSeconds = (milliseconds / 1000).floor().clamp(0, 359999);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _SimulationOverlayPainter extends CustomPainter {
  _SimulationOverlayPainter({
    required this.boxes,
    required this.roi,
    this.viewTop = 0,
    this.viewHeight = 1,
  });

  final List<SimulationBox> boxes;
  final List<SimulationPoint> roi;
  final double viewTop;
  final double viewHeight;

  double _viewY(double sourceY) => (sourceY - viewTop) / viewHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (roi.length >= 3) {
      final path = Path();
      for (var index = 0; index < roi.length; index++) {
        final point = Offset(
          roi[index].x * size.width,
          _viewY(roi[index].y) * size.height,
        );
        if (index == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()..color = AppColors.warning.withValues(alpha: 0.14),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.warning.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    for (final box in boxes) {
      final rect = Rect.fromLTWH(
        box.x * size.width,
        _viewY(box.y) * size.height,
        box.width * size.width,
        box.height / viewHeight * size.height,
      );
      if (rect.right <= 0 ||
          rect.left >= size.width ||
          rect.bottom <= 0 ||
          rect.top >= size.height) {
        continue;
      }
      final color = box.violation
          ? AppColors.danger
          : box.isBus
          ? AppColors.warning
          : AppColors.success;
      canvas.drawRect(
        rect,
        Paint()
          ..color = color.withValues(alpha: 0.14)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = box.violation ? 2.4 : 1.8,
      );

      final label = box.violation
          ? '${box.label} ${(box.confidence * 100).round()}% • BUSWAY'
          : '${box.label} ${(box.confidence * 100).round()}%';
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: (size.width * 0.024).clamp(8.0, 12.0),
            fontWeight: FontWeight.w600,
            color: box.isBus && !box.violation ? AppColors.navy : Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.62);
      final labelWidth = textPainter.width + 10;
      final labelHeight = textPainter.height + 6;
      final labelTop = (rect.top - labelHeight).clamp(0.0, size.height);
      final labelRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left, labelTop.toDouble(), labelWidth, labelHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        labelRect,
        Paint()..color = color.withValues(alpha: 0.92),
      );
      textPainter.paint(canvas, Offset(rect.left + 5, labelTop.toDouble() + 3));
    }
  }

  @override
  bool shouldRepaint(covariant _SimulationOverlayPainter oldDelegate) =>
      oldDelegate.boxes != boxes ||
      oldDelegate.roi != roi ||
      oldDelegate.viewTop != viewTop ||
      oldDelegate.viewHeight != viewHeight;
}

class _FeedBadge extends StatelessWidget {
  const _FeedBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViolationAlert extends StatelessWidget {
  const _ViolationAlert({
    required this.vehicle,
    required this.count,
    required this.onOpen,
  });

  final SimulationBox vehicle;
  final int count;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final message = count > 1
        ? '$count kendaraan terdeteksi di jalur busway.'
        : '${vehicle.label} terdeteksi di jalur busway.';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTypography.caption.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onOpen != null)
            TextButton(
              onPressed: onOpen,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.danger,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 32),
              ),
              child: const Text('Lihat'),
            ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: 6),
          Text(value, style: AppTypography.title.copyWith(fontSize: 16)),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}

class _VideoLoading extends StatelessWidget {
  const _VideoLoading({required this.camera});

  final SimulationCamera camera;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: camera.displayAspectRatio,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: AppRadius.lgAll,
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      ),
    );
  }
}

class _VideoError extends StatelessWidget {
  const _VideoError({required this.message, required this.cameraName});

  final String message;
  final String cameraName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: AppRadius.lgAll,
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.videocam_off_rounded,
                  color: Colors.white,
                  size: 32,
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMuted.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  cameraName,
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Pastikan aset video sudah terdaftar di pubspec.yaml.',
          style: AppTypography.labelSmall.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
