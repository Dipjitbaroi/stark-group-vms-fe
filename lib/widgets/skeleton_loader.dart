import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Smooth pulsing skeleton shimmer wrapper shared across all skeleton placeholders.
class SkeletonPulse extends StatefulWidget {
  final Widget Function(BuildContext context, Color baseColor) builder;

  const SkeletonPulse({super.key, required this.builder});

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Color?> _colorAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _colorAnim = ColorTween(
      begin: const Color(0xFFE5E7EB),
      end: const Color(0xFFF3F4F6),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnim,
      builder: (context, _) =>
          widget.builder(context, _colorAnim.value ?? const Color(0xFFE5E7EB)),
    );
  }
}

/// Basic rounded skeleton placeholder bar / rectangle.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final Color color;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 6,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Table skeleton matching the Vehicle, Driver, and Maintenance table style.
class TableSkeletonLoader extends StatelessWidget {
  final int rows;
  final int columns;

  const TableSkeletonLoader({
    super.key,
    this.rows = 6,
    this.columns = 6,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      builder: (context, color) => Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Skeleton
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: const BoxDecoration(
                color: Color(0xFFF9FAFB),
                borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: List.generate(columns, (i) {
                  return Expanded(
                    flex: i == 0 || i == 2 ? 3 : 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: SkeletonBox(height: 11, borderRadius: 4, color: color),
                    ),
                  );
                }),
              ),
            ),

            // Rows Skeleton
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: rows,
              separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
              itemBuilder: (_, idx) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    // Leading avatar / icon + 2 text lines
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          SkeletonBox(width: 32, height: 32, borderRadius: 6, color: color),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBox(height: 13, width: 100, color: color),
                                const SizedBox(height: 5),
                                SkeletonBox(height: 10, width: 70, color: color),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ...List.generate(columns - 2, (c) {
                      return Expanded(
                        flex: c == 1 ? 3 : 2,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: SkeletonBox(
                            height: c == columns - 3 ? 22 : 13,
                            borderRadius: c == columns - 3 ? 10 : 5,
                            color: color,
                          ),
                        ),
                      );
                    }),
                    SkeletonBox(width: 24, height: 24, borderRadius: 6, color: color),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton loader for the Documents Vault list & cards.
class DocumentListSkeletonLoader extends StatelessWidget {
  final int items;

  const DocumentListSkeletonLoader({super.key, this.items = 4});

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      builder: (context, color) => ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 44, height: 44, borderRadius: 8, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SkeletonBox(width: 150, height: 15, color: color),
                        const SizedBox(width: 10),
                        SkeletonBox(width: 82, height: 20, borderRadius: 8, color: color),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SkeletonBox(width: 210, height: 12, color: color),
                    const SizedBox(height: 10),
                    SkeletonBox(height: 32, borderRadius: 6, color: color),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SkeletonBox(width: 80, height: 20, borderRadius: 4, color: color),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SkeletonBox(width: 28, height: 28, borderRadius: 6, color: color),
                      const SizedBox(width: 6),
                      SkeletonBox(width: 28, height: 28, borderRadius: 6, color: color),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact list skeleton for modal tabs (Vehicle Details Documents / Maintenance tabs).
class ModalListSkeletonLoader extends StatelessWidget {
  final int items;

  const ModalListSkeletonLoader({super.key, this.items = 4});

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      builder: (context, color) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SkeletonBox(width: 180, height: 14, color: color),
                SkeletonBox(width: 120, height: 34, borderRadius: 8, color: color),
              ],
            ),
            const SizedBox(height: 16),
            ...List.generate(items, (i) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    SkeletonBox(width: 34, height: 34, borderRadius: 6, color: color),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 160, height: 13, color: color),
                          const SizedBox(height: 6),
                          SkeletonBox(width: 220, height: 11, color: color),
                        ],
                      ),
                    ),
                    SkeletonBox(width: 72, height: 22, borderRadius: 8, color: color),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Full dashboard skeleton matching KPI grid, interactive charts, and tables.
class DashboardSkeletonLoader extends StatelessWidget {
  const DashboardSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 900;
    final isMobile = screenWidth < 600;

    return SkeletonPulse(
      builder: (context, color) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar skeleton
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SkeletonBox(width: isMobile ? 160 : 250, height: 14, color: color),
                  SkeletonBox(width: isMobile ? 110 : 180, height: 28, borderRadius: 8, color: color),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // KPI grid skeleton
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                int cols = w < 540 ? 1 : (w < 860 ? 2 : (w < 1240 ? 3 : 6));
                const spacing = 12.0;
                final cardW = cols == 1 ? w : (w - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: List.generate(6, (_) {
                    return Container(
                      width: cardW,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              SkeletonBox(width: 90, height: 10, color: color),
                              SkeletonBox(width: 28, height: 28, borderRadius: 7, color: color),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SkeletonBox(width: 60, height: 24, color: color),
                          const SizedBox(height: 8),
                          SkeletonBox(width: 110, height: 11, color: color),
                        ],
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(height: 20),

            // Two chart cards skeleton
            if (isCompact) ...[
              _chartSkeletonCard(color, isDonut: true),
              const SizedBox(height: 16),
              _chartSkeletonCard(color, isDonut: true),
              const SizedBox(height: 16),
              _chartSkeletonCard(color, isDonut: false),
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _chartSkeletonCard(color, isDonut: true)),
                  const SizedBox(width: 16),
                  Expanded(child: _chartSkeletonCard(color, isDonut: true)),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: _chartSkeletonCard(color, isDonut: false)),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: _chartSkeletonCard(color, isDonut: true)),
                ],
              ),
            ],
            const SizedBox(height: 20),

            // Bottom tables skeleton
            const TableSkeletonLoader(rows: 4, columns: 4),
          ],
        ),
      ),
    );
  }

  Widget _chartSkeletonCard(Color color, {required bool isDonut}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 150, height: 14, color: color),
                  const SizedBox(height: 6),
                  SkeletonBox(width: 210, height: 11, color: color),
                ],
              ),
              SkeletonBox(width: 90, height: 26, borderRadius: 8, color: color),
            ],
          ),
          const Divider(height: 24, color: AppColors.border),
          if (isDonut)
            Row(
              children: [
                SkeletonBox(width: 150, height: 150, borderRadius: 75, color: color),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: List.generate(3, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SkeletonBox(height: 30, borderRadius: 8, color: color),
                      );
                    }),
                  ),
                ),
              ],
            )
          else
            SkeletonBox(height: 190, borderRadius: 8, color: color),
        ],
      ),
    );
  }
}

/// Full-screen session restore skeleton shown during initial boot.
class AppSessionSkeletonLoader extends StatelessWidget {
  const AppSessionSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final showSidebar = screenWidth >= 900;

    return Scaffold(
      backgroundColor: AppColors.softGray,
      body: Row(
        children: [
          if (showSidebar)
            Container(
              width: 260,
              color: AppColors.deepBlue,
              padding: const EdgeInsets.all(20),
              child: SkeletonPulse(
                builder: (context, color) {
                  final darkTone = Colors.white.withValues(alpha: 0.14);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 160, height: 34, borderRadius: 8, color: darkTone),
                      const SizedBox(height: 28),
                      ...List.generate(6, (_) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SkeletonBox(height: 38, borderRadius: 8, color: darkTone),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          const Expanded(
            child: SafeArea(
              child: DashboardSkeletonLoader(),
            ),
          ),
        ],
      ),
    );
  }
}
