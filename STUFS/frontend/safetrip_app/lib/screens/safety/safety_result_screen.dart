// lib/screens/safety/safety_result_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math;

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../models/models.dart';

class SafetyResultScreen extends ConsumerStatefulWidget {
  const SafetyResultScreen({super.key});

  @override
  ConsumerState<SafetyResultScreen> createState() => _SafetyResultScreenState();
}

class _SafetyResultScreenState extends ConsumerState<SafetyResultScreen> {
  bool _requestedAlternates = false;

  void _loadAlternatesIfNeeded(SafetyScoreResult result) {
    if (_requestedAlternates) return;

    final safetyState = ref.read(safetyProvider.notifier);
    final cityName = (safetyState.lastCity != null &&
            safetyState.lastCity!.trim().isNotEmpty)
        ? safetyState.lastCity!.trim()
        : result.city;

    _requestedAlternates = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(nearbyAlternatesProvider.notifier).load(
            cityName: cityName,
            diseases: safetyState.lastDiseases,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(safetyProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Safety Report'),
        backgroundColor: AppColors.surface,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: state.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text('Analyzing safety data…',
                  style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 48, color: AppColors.unsafe),
                const SizedBox(height: 12),
                Text(e.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
        data: (result) {
          if (result == null) {
            return const Center(child: Text('No result available.'));
          }
          _loadAlternatesIfNeeded(result);
          return _ResultBody(result: result);
        },
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  final SafetyScoreResult result;
  const _ResultBody({required this.result});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Score gauge card ─────────────────────────────────────────
          _ScoreGaugeCard(result: result),
          const SizedBox(height: 16),

          // ── Environment data ─────────────────────────────────────────
          Row(
            children: [
              Expanded(child: _AqiCard(result: result)),
              const SizedBox(width: 12),
              Expanded(child: _CrimeCard(result: result)),
            ],
          ),
          const SizedBox(height: 12),

          // ── Weather card ─────────────────────────────────────────────
          _WeatherCard(weather: result.weather),
          const SizedBox(height: 12),

          // ── Health impact ─────────────────────────────────────────────
          if (result.healthPenalty > 0.01) _HealthImpactCard(result: result),

          // ── Risk factors ─────────────────────────────────────────────
          if (result.risks.isNotEmpty) ...[
            const SizedBox(height: 12),
            _RiskFactorsCard(risks: result.risks),
          ],

          // ── Data source badge ─────────────────────────────────────────
          const SizedBox(height: 16),
          _DataSourceBadge(source: result.aqiSource),
          const SizedBox(height: 16),
          const _NearbyAlternatesSection(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _NearbyAlternatesSection extends ConsumerWidget {
  const _NearbyAlternatesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultState = ref.watch(safetyProvider);
    final alternatesState = ref.watch(nearbyAlternatesProvider);
    final result = resultState.valueOrNull;

    if (result == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nearby safer alternatives',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (result.destinationLatitude != null &&
            result.destinationLongitude != null)
          _AlternatesMap(
            destinationLatitude: result.destinationLatitude!,
            destinationLongitude: result.destinationLongitude!,
            alternates: alternatesState.valueOrNull ?? const [],
          ),
        const SizedBox(height: 12),
        alternatesState.when(
          loading: () => const _AlternatesLoadingCard(),
          error: (e, _) => _AlternatesErrorCard(message: e.toString()),
          data: (items) {
            final list = items ?? const <NearbyAlternateItem>[];
            if (list.isEmpty) {
              return const _AlternatesEmptyCard();
            }
            return Column(
              children: list
                  .map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _AlternateTile(item: item),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _AlternatesMap extends StatelessWidget {
  final double destinationLatitude;
  final double destinationLongitude;
  final List<NearbyAlternateItem> alternates;

  const _AlternatesMap({
    required this.destinationLatitude,
    required this.destinationLongitude,
    required this.alternates,
  });

  List<_PreviewPoint> get _points => [
        _PreviewPoint(
          latitude: destinationLatitude,
          longitude: destinationLongitude,
          label: 'Destination',
          isDestination: true,
          color: const Color(0xFFE53935),
        ),
        ...alternates.take(8).map(
              (item) => _PreviewPoint(
                latitude: item.latitude,
                longitude: item.longitude,
                label: item.city,
                isDestination: false,
                color: const Color(0xFF4FC3F7),
              ),
            ),
      ];

  Widget _emptyPreview() {
    return Container(
      width: double.infinity,
      height: 240,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: const Center(
        child: Text(
          'No nearby cities matched the current safety search.',
          style: TextStyle(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (alternates.isEmpty) {
      return _emptyPreview();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _SafetyMapPainter(points: _points),
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x00000000), Color(0x990B0D10)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Location preview',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${alternates.length} safer alternatives nearby',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _PreviewLegendChip(
                    color: Color(0xFFE53935),
                    label: 'Destination',
                  ),
                  SizedBox(height: 8),
                  _PreviewLegendChip(
                    color: Color(0xFF4FC3F7),
                    label: 'Alternatives',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewPoint {
  final double latitude;
  final double longitude;
  final String label;
  final bool isDestination;
  final Color color;

  const _PreviewPoint({
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.isDestination,
    required this.color,
  });
}

class _PreviewLegendChip extends StatelessWidget {
  final Color color;
  final String label;

  const _PreviewLegendChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xAA121418),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyMapPainter extends CustomPainter {
  final List<_PreviewPoint> points;

  const _SafetyMapPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundRect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF13161A), Color(0xFF0B0D10)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(backgroundRect);
    canvas.drawRect(backgroundRect, bgPaint);

    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 1;
    for (var i = 1; i < 5; i++) {
      final dx = size.width * i / 5;
      final dy = size.height * i / 5;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    if (points.isEmpty) {
      return;
    }

    final latitudes = points.map((p) => p.latitude).toList();
    final longitudes = points.map((p) => p.longitude).toList();
    final minLat = latitudes.reduce(math.min);
    final maxLat = latitudes.reduce(math.max);
    final minLon = longitudes.reduce(math.min);
    final maxLon = longitudes.reduce(math.max);

    final latSpan = math.max(0.15, (maxLat - minLat).abs() * 1.2);
    final lonSpan = math.max(0.15, (maxLon - minLon).abs() * 1.2);
    final centerLat = (maxLat + minLat) / 2;
    final centerLon = (maxLon + minLon) / 2;
    final mapMinLat = centerLat - latSpan / 2;
    final mapMaxLat = centerLat + latSpan / 2;
    final mapMinLon = centerLon - lonSpan / 2;
    final mapMaxLon = centerLon + lonSpan / 2;

    Offset project(_PreviewPoint point) {
      final x = (point.longitude - mapMinLon) /
              (mapMaxLon - mapMinLon) *
              (size.width - 48) +
          24;
      final y = (mapMaxLat - point.latitude) /
              (mapMaxLat - mapMinLat) *
              (size.height - 48) +
          24;
      return Offset(
        x.clamp(24.0, size.width - 24.0),
        y.clamp(24.0, size.height - 24.0),
      );
    }

    final destination = points.firstWhere((p) => p.isDestination);
    final destinationOffset = project(destination);

    for (final point in points.where((p) => !p.isDestination)) {
      final offset = project(point);
      final linePaint = Paint()
        ..color = point.color.withOpacity(0.35)
        ..strokeWidth = 2;
      canvas.drawLine(destinationOffset, offset, linePaint);
    }

    for (final point in points) {
      final offset = project(point);
      final isDestination = point.isDestination;
      final outerPaint = Paint()
        ..color = point.color.withOpacity(isDestination ? 0.28 : 0.22)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(offset, isDestination ? 16 : 12, outerPaint);

      final innerPaint = Paint()
        ..color = point.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(offset, isDestination ? 8 : 6, innerPaint);

      final labelPainter = TextPainter(
        text: TextSpan(
          text: isDestination ? 'You are here' : point.label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.88),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: size.width * 0.45);

      final labelOffset = Offset(
        (offset.dx + 14).clamp(8.0, size.width - labelPainter.width - 8.0),
        (offset.dy - 10).clamp(8.0, size.height - labelPainter.height - 8.0),
      );
      labelPainter.paint(canvas, labelOffset);
    }
  }

  @override
  bool shouldRepaint(covariant _SafetyMapPainter oldDelegate) =>
      oldDelegate.points != points;
}

class _AlternatesLoadingCard extends StatelessWidget {
  const _AlternatesLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primary),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Finding nearby safer alternatives…',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlternatesErrorCard extends StatelessWidget {
  final String message;

  const _AlternatesErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _AlternatesEmptyCard extends StatelessWidget {
  const _AlternatesEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: const Text(
        'No nearby safe alternatives were found for the selected city and conditions.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}

class _AlternateTile extends StatelessWidget {
  final NearbyAlternateItem item;

  const _AlternateTile({required this.item});

  Color get _statusColor {
    switch (item.status) {
      case 'Safe':
        return AppColors.safe;
      case 'Moderate':
        return AppColors.moderate;
      default:
        return AppColors.unsafe;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${item.rank}',
                style: TextStyle(
                  color: _statusColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.city,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${item.country} · ${item.distanceKm.toStringAsFixed(1)} km',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.dataMode,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${item.scorePercent}',
                  style: TextStyle(
                    color: _statusColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'AQI ${item.aqi.toInt()}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Score Gauge ───────────────────────────────────────────────────────────────

class _ScoreGaugeCard extends StatefulWidget {
  final SafetyScoreResult result;
  const _ScoreGaugeCard({required this.result});

  @override
  State<_ScoreGaugeCard> createState() => _ScoreGaugeCardState();
}

class _ScoreGaugeCardState extends State<_ScoreGaugeCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on_rounded,
                  color: AppColors.primary, size: 18),
              const SizedBox(width: 4),
              Text(
                r.city,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AnimatedBuilder(
            animation: _anim,
            builder: (_, __) => CustomPaint(
              size: const Size(200, 110),
              painter: _GaugePainter(
                progress: _anim.value * r.score,
                color: r.statusColor,
              ),
              child: SizedBox(
                width: 200,
                height: 110,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${(_anim.value * r.scorePercent).toInt()}',
                      style: TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w800,
                        color: r.statusColor,
                        height: 1,
                      ),
                    ),
                    const Text(
                      'out of 100',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: r.statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  r.status == 'Safe'
                      ? Icons.check_circle_rounded
                      : r.status == 'Moderate'
                          ? Icons.warning_rounded
                          : Icons.cancel_rounded,
                  color: r.statusColor,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  r.status,
                  style: TextStyle(
                    color: r.statusColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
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

// ── Gauge Painter ─────────────────────────────────────────────────────────────

class _GaugePainter extends CustomPainter {
  final double progress;
  final Color color;

  _GaugePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height;
    final radius = size.width / 2 - 10;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    // Background arc
    final bgPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(rect, math.pi, math.pi, false, bgPaint);

    // Foreground arc
    final fgPaint = Paint()
      ..color = color
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(rect, math.pi, math.pi * progress, false, fgPaint);
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.progress != progress;
}

// ── AQI Card ──────────────────────────────────────────────────────────────────

class _AqiCard extends StatelessWidget {
  final SafetyScoreResult result;
  const _AqiCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final cat = result.aqiCategory;
    final color = result.aqi <= 50
        ? AppColors.safe
        : result.aqi <= 100
            ? AppColors.moderate
            : AppColors.unsafe;

    return _MetricCard(
      icon: Icons.air_rounded,
      iconColor: color,
      title: 'Air Quality',
      value: result.aqi.toStringAsFixed(0),
      unit: 'AQI',
      subtitle: cat,
      color: color,
    );
  }
}

// ── Crime Card ────────────────────────────────────────────────────────────────

class _CrimeCard extends StatelessWidget {
  final SafetyScoreResult result;
  const _CrimeCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final color = result.crimeIndex < 30
        ? AppColors.safe
        : result.crimeIndex < 60
            ? AppColors.moderate
            : AppColors.unsafe;
    final label = result.crimeIndex < 30
        ? 'Low Crime'
        : result.crimeIndex < 60
            ? 'Moderate'
            : 'High Crime';

    return _MetricCard(
      icon: Icons.security_rounded,
      iconColor: color,
      title: 'Crime Index',
      value: result.crimeIndex.toStringAsFixed(1),
      unit: '/100',
      subtitle: label,
      color: color,
    );
  }
}

// ── Generic metric card ───────────────────────────────────────────────────────

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String unit;
  final String subtitle;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.unit,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              text: value,
              style: TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w800, color: color),
              children: [
                TextSpan(
                  text: unit,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(subtitle,
              style: TextStyle(
                  fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ── Weather Card ──────────────────────────────────────────────────────────────

class _WeatherCard extends StatelessWidget {
  final WeatherData weather;
  const _WeatherCard({required this.weather});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.wb_sunny_rounded, color: AppColors.moderate, size: 20),
              SizedBox(width: 8),
              Text('Live Weather',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _WeatherItem(
                  icon: Icons.thermostat_rounded,
                  value: '${weather.temp.toStringAsFixed(0)}°C',
                  label: 'Temperature'),
              _WeatherItem(
                  icon: Icons.water_drop_rounded,
                  value: '${weather.humidity.toStringAsFixed(0)}%',
                  label: 'Humidity'),
              _WeatherItem(
                  icon: Icons.air_rounded,
                  value: '${weather.windSpeed.toStringAsFixed(1)} m/s',
                  label: 'Wind'),
              _WeatherItem(
                  icon: Icons.wb_sunny_outlined,
                  value: weather.uvi.toStringAsFixed(1),
                  label: 'UV Index'),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeatherItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _WeatherItem(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.textPrimary)),
        Text(label,
            style:
                const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }
}

// ── Health Impact Card ────────────────────────────────────────────────────────

class _HealthImpactCard extends StatelessWidget {
  final SafetyScoreResult result;
  const _HealthImpactCard({required this.result});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.unsafe.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.health_and_safety_rounded,
                  color: AppColors.unsafe, size: 20),
              SizedBox(width: 8),
              Text('Health Impact',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Base Score',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                    Text(
                      '${(result.baseScore * 100).toInt()}',
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.safe),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded,
                  color: AppColors.textHint),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('With Conditions',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                    Text(
                      '${result.scorePercent}',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: result.statusColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '− ${(result.healthPenalty * 100).toInt()} points due to your health conditions in this environment',
            style: const TextStyle(fontSize: 12, color: AppColors.unsafe),
          ),
        ],
      ),
    );
  }
}

// ── Risk Factors Card ─────────────────────────────────────────────────────────

class _RiskFactorsCard extends StatelessWidget {
  final List<String> risks;
  const _RiskFactorsCard({required this.risks});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.unsafe.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.warning_amber_rounded,
                    color: AppColors.unsafe, size: 18),
              ),
              const SizedBox(width: 8),
              const Text('Risk Factors',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          ...risks.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child:
                          Icon(Icons.circle, size: 6, color: AppColors.unsafe),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(r,
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                              height: 1.4)),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

// ── Data Source Badge ─────────────────────────────────────────────────────────

class _DataSourceBadge extends StatelessWidget {
  final String source;
  const _DataSourceBadge({required this.source});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_done_rounded,
                color: AppColors.primary, size: 14),
            const SizedBox(width: 6),
            Text(
              'AQI: $source',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
