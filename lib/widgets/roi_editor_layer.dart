import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/simulation_model.dart';

class RoiEditorLayer extends StatefulWidget {
  const RoiEditorLayer({
    super.key,
    required this.roi,
    required this.onChanged,
    this.selectedIndex,
    this.onSelectedIndexChanged,
  });

  final List<SimulationPoint> roi;
  final ValueChanged<List<SimulationPoint>> onChanged;
  final int? selectedIndex;
  final ValueChanged<int?>? onSelectedIndexChanged;

  @override
  State<RoiEditorLayer> createState() => _RoiEditorLayerState();
}

enum _DragMode { none, vertex, polygon }

class _RoiEditorLayerState extends State<RoiEditorLayer> {
  static const _vertexHitRadius = 26.0;
  static const _edgeHitThreshold = 18.0;
  static const _maxPoints = 12;

  late List<SimulationPoint> _points = List.of(widget.roi);
  _DragMode _dragMode = _DragMode.none;
  int? _dragIndex;

  @override
  void didUpdateWidget(covariant RoiEditorLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.roi, widget.roi)) {
      _points = List.of(widget.roi);
    }
  }

  void _emit(List<SimulationPoint> next) {
    setState(() => _points = next);
    widget.onChanged(next);
  }

  void _select(int? index) {
    if (widget.selectedIndex == index) return;
    widget.onSelectedIndexChanged?.call(index);
  }

  void _handlePanStart(DragStartDetails details, Size size) {
    final position = details.localPosition;
    final vertex = _nearestVertex(position, size);
    if (vertex != null) {
      _dragMode = _DragMode.vertex;
      _dragIndex = vertex;
      _select(vertex);
      return;
    }
    final normalized = SimulationPoint(
      position.dx / size.width,
      position.dy / size.height,
    );
    if (isPointInPolygon(normalized, _points)) {
      _dragMode = _DragMode.polygon;
      _dragIndex = null;
      _select(null);
      return;
    }
    _dragMode = _DragMode.none;
    _dragIndex = null;
  }

  void _handlePanUpdate(DragUpdateDetails details, Size size) {
    if (_dragMode == _DragMode.none) return;
    final delta = details.delta;
    if (delta == Offset.zero) return;
    final deltaX = delta.dx / size.width;
    final deltaY = delta.dy / size.height;

    if (_dragMode == _DragMode.vertex) {
      final index = _dragIndex;
      if (index == null || index < 0 || index >= _points.length) return;
      final current = _points[index];
      final next = List<SimulationPoint>.of(_points);
      next[index] = SimulationPoint(
        (current.x + deltaX).clamp(0.0, 1.0).toDouble(),
        (current.y + deltaY).clamp(0.0, 1.0).toDouble(),
      );
      _emit(next);
      return;
    }

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (final point in _points) {
      minX = math.min(minX, point.x);
      maxX = math.max(maxX, point.x);
      minY = math.min(minY, point.y);
      maxY = math.max(maxY, point.y);
    }
    final clampedX = deltaX.clamp(-minX, 1.0 - maxX).toDouble();
    final clampedY = deltaY.clamp(-minY, 1.0 - maxY).toDouble();
    if (clampedX == 0 && clampedY == 0) return;
    _emit(
      _points
          .map(
            (point) => SimulationPoint(point.x + clampedX, point.y + clampedY),
          )
          .toList(growable: false),
    );
  }

  void _handlePanEnd() {
    _dragMode = _DragMode.none;
    _dragIndex = null;
  }

  void _handleTapUp(TapUpDetails details, Size size) {
    final position = details.localPosition;
    final vertex = _nearestVertex(position, size);
    if (vertex != null) {
      _select(vertex);
      return;
    }
    if (_points.length < _maxPoints) {
      final edge = _nearestEdge(position, size);
      if (edge != null) {
        final next = List<SimulationPoint>.of(_points)
          ..insert(edge.insertIndex, edge.point);
        _select(edge.insertIndex);
        _emit(next);
        return;
      }
    }
    _select(null);
  }

  int? _nearestVertex(Offset position, Size size) {
    int? nearest;
    var nearestDistance = double.infinity;
    for (var index = 0; index < _points.length; index++) {
      final point = Offset(
        _points[index].x * size.width,
        _points[index].y * size.height,
      );
      final distance = (point - position).distance;
      if (distance <= _vertexHitRadius && distance < nearestDistance) {
        nearest = index;
        nearestDistance = distance;
      }
    }
    return nearest;
  }

  _EdgeHit? _nearestEdge(Offset position, Size size) {
    _EdgeHit? nearest;
    var nearestDistance = double.infinity;
    for (var index = 0; index < _points.length; index++) {
      final start = Offset(
        _points[index].x * size.width,
        _points[index].y * size.height,
      );
      final end = Offset(
        _points[(index + 1) % _points.length].x * size.width,
        _points[(index + 1) % _points.length].y * size.height,
      );
      final segment = end - start;
      final lengthSquared = segment.dx * segment.dx + segment.dy * segment.dy;
      final toPosition = position - start;
      final t = lengthSquared == 0
          ? 0.0
          : ((toPosition.dx * segment.dx + toPosition.dy * segment.dy) /
                    lengthSquared)
                .clamp(0.0, 1.0)
                .toDouble();
      final closest = Offset(
        start.dx + segment.dx * t,
        start.dy + segment.dy * t,
      );
      final distance = (closest - position).distance;
      if (distance <= _edgeHitThreshold && distance < nearestDistance) {
        nearestDistance = distance;
        nearest = _EdgeHit(
          insertIndex: index + 1,
          point: SimulationPoint(
            (closest.dx / size.width).clamp(0.0, 1.0).toDouble(),
            (closest.dy / size.height).clamp(0.0, 1.0).toDouble(),
          ),
        );
      }
    }
    return nearest;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: (details) => _handleTapUp(details, size),
          onPanStart: (details) => _handlePanStart(details, size),
          onPanUpdate: (details) => _handlePanUpdate(details, size),
          onPanEnd: (_) => _handlePanEnd(),
          onPanCancel: _handlePanEnd,
          child: CustomPaint(
            painter: _RoiHandlePainter(
              points: _points,
              selectedIndex: widget.selectedIndex,
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _EdgeHit {
  const _EdgeHit({required this.insertIndex, required this.point});

  final int insertIndex;
  final SimulationPoint point;
}

class _RoiHandlePainter extends CustomPainter {
  _RoiHandlePainter({required this.points, required this.selectedIndex});

  final List<SimulationPoint> points;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < points.length; index++) {
      final center = Offset(
        points[index].x * size.width,
        points[index].y * size.height,
      );
      final selected = index == selectedIndex;
      final radius = selected ? 8.5 : 6.5;
      canvas.drawCircle(
        center,
        radius + 2.5,
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = selected ? AppColors.blue : Colors.white,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = selected ? Colors.white : AppColors.navy
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RoiHandlePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.selectedIndex != selectedIndex;
}
