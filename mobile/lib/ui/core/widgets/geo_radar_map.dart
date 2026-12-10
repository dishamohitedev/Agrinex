import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class GeoPin {
  const GeoPin({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.lat,
    required this.lng,
    required this.color,
    this.radiusKm = 0,
    this.distanceKm = 0,
  });

  final String id;
  final String label;
  final String subtitle;
  final double lat;
  final double lng;
  final Color color;
  final double radiusKm;
  final double distanceKm;
}

class GeoRadarMap extends StatefulWidget {
  const GeoRadarMap({
    super.key,
    required this.centerLat,
    required this.centerLng,
    required this.pins,
    this.radiusKm = 50,
    this.onPinTap,
  });

  final double centerLat;
  final double centerLng;
  final List<GeoPin> pins;
  final double radiusKm;
  final ValueChanged<GeoPin>? onPinTap;

  @override
  State<GeoRadarMap> createState() => _GeoRadarMapState();
}

class _GeoRadarMapState extends State<GeoRadarMap> {
  GeoPin? _selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: AppTheme.boneLight,
            borderRadius: BorderRadius.circular(18),
            border:
                Border.all(color: AppTheme.walnutBrown.withValues(alpha: 0.16)),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              final cx = w / 2;
              final cy = h / 2;
              final maxSpanDeg = math.max(0.15, widget.radiusKm / 111.0);

              return Stack(
                children: [
                  CustomPaint(
                    size: Size(w, h),
                    painter: _RadarGridPainter(
                      pins: widget.pins,
                      centerLat: widget.centerLat,
                      centerLng: widget.centerLng,
                      maxSpanDeg: maxSpanDeg,
                    ),
                  ),
                  // Farmer current farm pin at center
                  Positioned(
                    left: cx - 16,
                    top: cy - 16,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppTheme.bottleGreen,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppTheme.pureWhite, width: 2.5),
                      ),
                      child: const Icon(Icons.agriculture,
                          size: 17, color: AppTheme.pureWhite),
                    ),
                  ),
                  ...widget.pins.map((pin) {
                    final dx = ((pin.lng - widget.centerLng) / maxSpanDeg) *
                        (w * 0.42);
                    final dy = -((pin.lat - widget.centerLat) / maxSpanDeg) *
                        (h * 0.42);
                    final px = (cx + dx).clamp(18.0, w - 18.0);
                    final py = (cy + dy).clamp(18.0, h - 18.0);
                    final isSelected = _selected?.id == pin.id;
                    return Positioned(
                      left: px - 14,
                      top: py - 14,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selected = pin);
                          widget.onPinTap?.call(pin);
                        },
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: pin.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.bottleGreen
                                  : AppTheme.pureWhite,
                              width: isSelected ? 3 : 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: pin.color.withValues(alpha: 0.35),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.place,
                              size: 16, color: AppTheme.pureWhite),
                        ),
                      ),
                    );
                  }),
                  Positioned(
                    right: 10,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.pureWhite.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${widget.radiusKm.toInt()} km radius',
                        style: const TextStyle(
                            fontSize: 10.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (_selected != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _selected!.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: _selected!.color.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: _selected!.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_selected!.label} • ${_selected!.distanceKm} km away\n${_selected!.subtitle}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _RadarGridPainter extends CustomPainter {
  _RadarGridPainter({
    required this.pins,
    required this.centerLat,
    required this.centerLng,
    required this.maxSpanDeg,
  });

  final List<GeoPin> pins;
  final double centerLat;
  final double centerLng;
  final double maxSpanDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppTheme.walnutBrown.withValues(alpha: 0.14);

    for (final factor in [0.22, 0.36, 0.46]) {
      canvas.drawCircle(center, size.shortestSide * factor, ringPaint);
    }

    for (final pin in pins) {
      if (pin.radiusKm <= 0) continue;
      final dx = ((pin.lng - centerLng) / maxSpanDeg) * (size.width * 0.42);
      final dy = -((pin.lat - centerLat) / maxSpanDeg) * (size.height * 0.42);
      final pt = Offset(
        (center.dx + dx).clamp(18.0, size.width - 18.0),
        (center.dy + dy).clamp(18.0, size.height - 18.0),
      );
      canvas.drawCircle(
        pt,
        28,
        Paint()..color = pin.color.withValues(alpha: 0.16),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarGridPainter oldDelegate) =>
      oldDelegate.pins != pins || oldDelegate.maxSpanDeg != maxSpanDeg;
}
