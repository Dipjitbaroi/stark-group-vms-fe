import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Segment data for [InteractiveDonutChart].
class DonutChartSegment {
  final String label;
  final double value;
  final Color color;
  final VoidCallback? onTap;

  const DonutChartSegment({
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });
}

/// Interactive Donut / Pie Chart with hover/tap slice expansion,
/// dynamic center readout, and interactive legend.
class InteractiveDonutChart extends StatefulWidget {
  final List<DonutChartSegment> segments;
  final String centerTitle;
  final String centerSubtitle;
  final bool isPieMode;
  final double chartSize;

  const InteractiveDonutChart({
    super.key,
    required this.segments,
    required this.centerTitle,
    required this.centerSubtitle,
    this.isPieMode = false,
    this.chartSize = 176,
  });

  @override
  State<InteractiveDonutChart> createState() => _InteractiveDonutChartState();
}

class _InteractiveDonutChartState extends State<InteractiveDonutChart> {
  int? _activeIndex;

  double get _total => widget.segments.fold(0.0, (sum, s) => sum + (s.value > 0 ? s.value : 0));

  int? _hitTestSegment(Offset localPos, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    final outerRadius = math.min(size.width, size.height) / 2 - 6;
    final innerRadius = widget.isPieMode ? 0.0 : outerRadius * 0.56;

    if (dist > outerRadius + 4 || dist < innerRadius - 4) {
      return null;
    }

    double angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;

    final total = _total;
    if (total <= 0) return null;

    double cumulative = 0;
    for (int i = 0; i < widget.segments.length; i++) {
      final val = widget.segments[i].value > 0 ? widget.segments[i].value : 0.0;
      if (val <= 0) continue;
      final sweep = (val / total) * 2 * math.pi;
      if (angle >= cumulative && angle <= cumulative + sweep) {
        return i;
      }
      cumulative += sweep;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final total = _total;
    final activeSeg = (_activeIndex != null && _activeIndex! < widget.segments.length)
        ? widget.segments[_activeIndex!]
        : null;

    if (total <= 0) {
      return SizedBox(
        height: widget.chartSize,
        child: const Center(
          child: Text(
            'No data available yet',
            style: TextStyle(fontSize: 12, color: AppColors.charcoalMuted),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 360;
        final donutWidget = MouseRegion(
          onHover: (event) {
            final idx = _hitTestSegment(event.localPosition, Size.square(widget.chartSize));
            if (idx != _activeIndex) setState(() => _activeIndex = idx);
          },
          onExit: (_) => setState(() => _activeIndex = null),
          child: GestureDetector(
            onTapDown: (details) {
              final idx = _hitTestSegment(details.localPosition, Size.square(widget.chartSize));
              setState(() => _activeIndex = _activeIndex == idx ? null : idx);
              if (idx != null) {
                widget.segments[idx].onTap?.call();
              }
            },
            child: SizedBox(
              width: widget.chartSize,
              height: widget.chartSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(widget.chartSize),
                    painter: _DonutPainter(
                      segments: widget.segments,
                      activeIndex: _activeIndex,
                      isPieMode: widget.isPieMode,
                    ),
                  ),
                  if (!widget.isPieMode)
                    SizedBox(
                      width: widget.chartSize * 0.50,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            activeSeg != null
                                ? activeSeg.value.toInt().toString()
                                : widget.centerTitle,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: activeSeg?.color ?? AppColors.deepBlue,
                              height: 1.1,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            activeSeg != null
                                ? '${((activeSeg.value / total) * 100).toStringAsFixed(0)}% ${activeSeg.label}'
                                : widget.centerSubtitle,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.charcoalSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );

        final legendWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(widget.segments.length, (i) {
            final seg = widget.segments[i];
            final pct = total > 0 ? (seg.value / total) * 100 : 0.0;
            final isActive = _activeIndex == i;

            return MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _activeIndex = i),
              onExit: (_) => setState(() => _activeIndex = null),
              child: GestureDetector(
                onTap: () {
                  setState(() => _activeIndex = _activeIndex == i ? null : i);
                  seg.onTap?.call();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: isActive ? seg.color.withValues(alpha: 0.1) : AppColors.softGray,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isActive ? seg.color : AppColors.border,
                      width: isActive ? 1.2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: seg.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          seg.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                            color: AppColors.charcoal,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${seg.value.toInt()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: seg.color,
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '${pct.toStringAsFixed(0)}%',
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 11, color: AppColors.charcoalSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        );

        if (isNarrow) {
          return Column(
            children: [
              Center(child: donutWidget),
              const SizedBox(height: 14),
              legendWidget,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            donutWidget,
            const SizedBox(width: 20),
            Expanded(child: legendWidget),
          ],
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutChartSegment> segments;
  final int? activeIndex;
  final bool isPieMode;

  _DonutPainter({
    required this.segments,
    this.activeIndex,
    this.isPieMode = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold(0.0, (sum, s) => sum + (s.value > 0 ? s.value : 0));
    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) / 2 - 8;
    final innerRadius = isPieMode ? 0.0 : baseRadius * 0.58;

    double startAngle = -math.pi / 2;
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      if (seg.value <= 0) continue;

      final sweepAngle = (seg.value / total) * 2 * math.pi;
      final isActive = activeIndex == i;
      final outerR = isActive ? baseRadius + 5 : baseRadius;

      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.fill;

      if (isPieMode) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: outerR),
          startAngle,
          sweepAngle,
          true,
          paint,
        );
      } else {
        final path = Path()
          ..arcTo(Rect.fromCircle(center: center, radius: outerR), startAngle, sweepAngle, false)
          ..arcTo(Rect.fromCircle(center: center, radius: innerRadius), startAngle + sweepAngle, -sweepAngle, false)
          ..close();
        canvas.drawPath(path, paint);
      }

      if (segments.where((s) => s.value > 0).length > 1) {
        final dividerPaint = Paint()
          ..color = Colors.white
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke;
        final cosA = math.cos(startAngle);
        final sinA = math.sin(startAngle);
        canvas.drawLine(
          Offset(center.dx + innerRadius * cosA, center.dy + innerRadius * sinA),
          Offset(center.dx + outerR * cosA, center.dy + outerR * sinA),
          dividerPaint,
        );
      }

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.isPieMode != isPieMode ||
      oldDelegate.segments != segments;
}

/// Data point for [InteractiveTrendChart].
class TrendDataPoint {
  final String label;
  final double value;
  final int secondaryCount;
  final String tooltipTitle;
  final String tooltipSubtitle;

  const TrendDataPoint({
    required this.label,
    required this.value,
    this.secondaryCount = 0,
    required this.tooltipTitle,
    required this.tooltipSubtitle,
  });
}

/// Interactive Line + Area OR Bar Chart for time-series fleet analytics.
class InteractiveTrendChart extends StatefulWidget {
  final List<TrendDataPoint> points;
  final bool showBars;
  final Color primaryColor;
  final String Function(double) valueFormatter;
  final double height;

  const InteractiveTrendChart({
    super.key,
    required this.points,
    this.showBars = false,
    this.primaryColor = AppColors.corporateBlue,
    required this.valueFormatter,
    this.height = 230,
  });

  @override
  State<InteractiveTrendChart> createState() => _InteractiveTrendChartState();
}

class _InteractiveTrendChartState extends State<InteractiveTrendChart> {
  int? _hoveredIndex;

  int? _resolveIndex(double dx, double chartWidth) {
    if (widget.points.isEmpty) return null;
    const leftPad = 52.0;
    const rightPad = 16.0;
    final usableWidth = math.max(1.0, chartWidth - leftPad - rightPad);
    final relX = (dx - leftPad).clamp(0.0, usableWidth);

    if (widget.points.length == 1) return 0;

    if (widget.showBars) {
      final slotWidth = usableWidth / widget.points.length;
      return (relX / slotWidth).floor().clamp(0, widget.points.length - 1);
    } else {
      final step = usableWidth / (widget.points.length - 1);
      return (relX / step).round().clamp(0, widget.points.length - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: const Center(
          child: Text(
            'No time-series records available.',
            style: TextStyle(fontSize: 12, color: AppColors.charcoalMuted),
          ),
        ),
      );
    }

    final activePoint = (_hoveredIndex != null && _hoveredIndex! < widget.points.length)
        ? widget.points[_hoveredIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Interactive Tooltip Banner (always reserves subtle space or displays hovered datum)
        AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: activePoint != null
                ? widget.primaryColor.withValues(alpha: 0.08)
                : AppColors.softGray,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: activePoint != null ? widget.primaryColor.withValues(alpha: 0.4) : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                activePoint != null ? Icons.analytics_rounded : Icons.touch_app_outlined,
                size: 16,
                color: activePoint != null ? widget.primaryColor : AppColors.charcoalMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  activePoint != null
                      ? '${activePoint.tooltipTitle}  •  ${activePoint.tooltipSubtitle}'
                      : 'Hover or tap any point on the chart to inspect exact monthly metrics',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: activePoint != null ? FontWeight.w700 : FontWeight.w500,
                    color: activePoint != null ? AppColors.charcoal : AppColors.charcoalSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),

        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return MouseRegion(
              cursor: SystemMouseCursors.precise,
              onHover: (e) {
                final idx = _resolveIndex(e.localPosition.dx, width);
                if (idx != _hoveredIndex) setState(() => _hoveredIndex = idx);
              },
              onExit: (_) => setState(() => _hoveredIndex = null),
              child: GestureDetector(
                onTapDown: (d) {
                  final idx = _resolveIndex(d.localPosition.dx, width);
                  setState(() => _hoveredIndex = _hoveredIndex == idx ? null : idx);
                },
                child: SizedBox(
                  height: widget.height,
                  width: width,
                  child: CustomPaint(
                    painter: _TrendChartPainter(
                      points: widget.points,
                      hoveredIndex: _hoveredIndex,
                      showBars: widget.showBars,
                      primaryColor: widget.primaryColor,
                      valueFormatter: widget.valueFormatter,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<TrendDataPoint> points;
  final int? hoveredIndex;
  final bool showBars;
  final Color primaryColor;
  final String Function(double) valueFormatter;

  _TrendChartPainter({
    required this.points,
    required this.hoveredIndex,
    required this.showBars,
    required this.primaryColor,
    required this.valueFormatter,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 52.0;
    const double rightPad = 16.0;
    const double topPad = 14.0;
    const double bottomPad = 28.0;

    final chartWidth = math.max(1.0, size.width - leftPad - rightPad);
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);

    double maxVal = 0.0;
    for (final p in points) {
      if (p.value > maxVal) maxVal = p.value;
    }
    if (maxVal <= 0) maxVal = 10.0;
    maxVal = maxVal * 1.15;

    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    // Horizontal grid lines + Y-axis labels
    const gridSteps = 4;
    for (int i = 0; i <= gridSteps; i++) {
      final ratio = i / gridSteps;
      final y = topPad + chartHeight * (1 - ratio);
      canvas.drawLine(Offset(leftPad, y), Offset(leftPad + chartWidth, y), gridPaint);

      final labelVal = maxVal * ratio;
      final tp = TextPainter(
        text: TextSpan(
          text: valueFormatter(labelVal),
          style: const TextStyle(fontSize: 10, color: AppColors.charcoalMuted, fontWeight: FontWeight.w500),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftPad - 6);
      tp.paint(canvas, Offset(leftPad - tp.width - 6, y - tp.height / 2));
    }

    if (showBars) {
      final slotWidth = chartWidth / points.length;
      final barWidth = math.min(34.0, slotWidth * 0.56);

      for (int i = 0; i < points.length; i++) {
        final p = points[i];
        final isHovered = hoveredIndex == i;
        final cx = leftPad + slotWidth * i + slotWidth / 2;
        final barH = (p.value / maxVal) * chartHeight;
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barWidth / 2, topPad + chartHeight - barH, barWidth, math.max(2, barH)),
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        );

        final barPaint = Paint()
          ..color = isHovered ? AppColors.deepBlue : primaryColor.withValues(alpha: 0.85);
        canvas.drawRRect(rect, barPaint);

        _paintXLabel(canvas, p.label, cx, size.height - bottomPad + 7, isHovered);
      }
    } else {
      final offsets = <Offset>[];
      final step = points.length > 1 ? chartWidth / (points.length - 1) : 0.0;

      for (int i = 0; i < points.length; i++) {
        final x = points.length == 1 ? leftPad + chartWidth / 2 : leftPad + i * step;
        final y = topPad + chartHeight - (points[i].value / maxVal) * chartHeight;
        offsets.add(Offset(x, y));
      }

      // Crosshair line on hover
      if (hoveredIndex != null && hoveredIndex! < offsets.length) {
        final hx = offsets[hoveredIndex!].dx;
        canvas.drawLine(
          Offset(hx, topPad),
          Offset(hx, topPad + chartHeight),
          Paint()
            ..color = primaryColor.withValues(alpha: 0.35)
            ..strokeWidth = 1.5,
        );
      }

      // Area gradient fill
      if (offsets.length > 1) {
        final areaPath = Path()..moveTo(offsets.first.dx, topPad + chartHeight);
        for (int i = 0; i < offsets.length; i++) {
          if (i == 0) {
            areaPath.lineTo(offsets[0].dx, offsets[0].dy);
          } else {
            final prev = offsets[i - 1];
            final curr = offsets[i];
            final midX = (prev.dx + curr.dx) / 2;
            areaPath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
          }
        }
        areaPath.lineTo(offsets.last.dx, topPad + chartHeight);
        areaPath.close();

        final areaPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              primaryColor.withValues(alpha: 0.28),
              primaryColor.withValues(alpha: 0.02),
            ],
          ).createShader(Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight));
        canvas.drawPath(areaPath, areaPaint);

        // Smooth line stroke
        final linePath = Path()..moveTo(offsets[0].dx, offsets[0].dy);
        for (int i = 1; i < offsets.length; i++) {
          final prev = offsets[i - 1];
          final curr = offsets[i];
          final midX = (prev.dx + curr.dx) / 2;
          linePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
        }
        canvas.drawPath(
          linePath,
          Paint()
            ..color = primaryColor
            ..strokeWidth = 2.6
            ..style = PaintingStyle.stroke,
        );
      }

      // Nodes & X-axis labels
      final labelStep = points.length > 8 ? 2 : 1;
      for (int i = 0; i < offsets.length; i++) {
        final pt = offsets[i];
        final isHovered = hoveredIndex == i;

        canvas.drawCircle(
          pt,
          isHovered ? 6 : 4,
          Paint()..color = isHovered ? AppColors.deepBlue : primaryColor,
        );
        canvas.drawCircle(
          pt,
          isHovered ? 3 : 2,
          Paint()..color = Colors.white,
        );

        if (i % labelStep == 0 || isHovered || i == offsets.length - 1) {
          _paintXLabel(canvas, points[i].label, pt.dx, size.height - bottomPad + 7, isHovered);
        }
      }
    }
  }

  void _paintXLabel(Canvas canvas, String text, double centerX, double topY, bool highlighted) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
          color: highlighted ? AppColors.deepBlue : AppColors.charcoalSecondary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(centerX - tp.width / 2, topY));
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) =>
      oldDelegate.hoveredIndex != hoveredIndex ||
      oldDelegate.showBars != showBars ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.points != points;
}

/// Segment inside a stacked horizontal bar.
class StackedBarSegment {
  final String label;
  final int count;
  final Color color;

  const StackedBarSegment({
    required this.label,
    required this.count,
    required this.color,
  });
}

/// Interactive Horizontal Stacked Bar Breakdown row item.
class InteractiveStackedBarList extends StatefulWidget {
  final List<String> labels;
  final List<List<StackedBarSegment>> rows;
  final List<StackedBarSegment> legendItems;

  const InteractiveStackedBarList({
    super.key,
    required this.labels,
    required this.rows,
    required this.legendItems,
  });

  @override
  State<InteractiveStackedBarList> createState() => _InteractiveStackedBarListState();
}

class _InteractiveStackedBarListState extends State<InteractiveStackedBarList> {
  int? _hoveredRow;

  @override
  Widget build(BuildContext context) {
    if (widget.rows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text('No category data available.', style: TextStyle(fontSize: 12, color: AppColors.charcoalMuted)),
        ),
      );
    }

    int maxTotal = 1;
    for (final row in widget.rows) {
      final sum = row.fold<int>(0, (acc, s) => acc + s.count);
      if (sum > maxTotal) maxTotal = sum;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: widget.legendItems.map((item) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 9, height: 9, decoration: BoxDecoration(color: item.color, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 5),
                Text(item.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.charcoalSecondary)),
              ],
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        ...List.generate(widget.rows.length, (i) {
          final label = widget.labels[i];
          final segments = widget.rows[i];
          final rowTotal = segments.fold<int>(0, (acc, s) => acc + s.count);
          final isHovered = _hoveredRow == i;
          final barRatio = rowTotal / maxTotal;

          return MouseRegion(
            onEnter: (_) => setState(() => _hoveredRow = i),
            onExit: (_) => setState(() => _hoveredRow = null),
            child: GestureDetector(
              onTap: () => setState(() => _hoveredRow = _hoveredRow == i ? null : i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isHovered ? AppColors.corporateBlueTint.withValues(alpha: 0.65) : AppColors.softGray,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isHovered ? AppColors.corporateBlue : AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '$rowTotal total',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.deepBlue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final trackWidth = math.max(12.0, constraints.maxWidth * barRatio);
                        return Stack(
                          children: [
                            Container(
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.border.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: SizedBox(
                                width: trackWidth,
                                height: 10,
                                child: Row(
                                  children: segments.where((s) => s.count > 0).map((s) {
                                    return Expanded(
                                      flex: s.count,
                                      child: Tooltip(
                                        message: '${s.label}: ${s.count}',
                                        child: Container(color: s.color),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    if (isHovered) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: segments.where((s) => s.count > 0).map((s) {
                          return Text(
                            '${s.label}: ${s.count}',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: s.color),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
