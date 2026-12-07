import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/industrial_card.dart';
import '../data/metrics_repository.dart';

class BodyMetricsScreen extends ConsumerStatefulWidget {
  const BodyMetricsScreen({super.key});

  @override
  ConsumerState<BodyMetricsScreen> createState() => _BodyMetricsScreenState();
}

class _BodyMetricsScreenState extends ConsumerState<BodyMetricsScreen> {
  String? _deletingId;

  Future<void> _handleDelete(String id) async {
    if (_deletingId == id) {
      try {
        await ref.read(bodyMetricsProvider.notifier).deleteLog(id);
        if (mounted) setState(() => _deletingId = null);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(extractApiError(e, fallback: 'Delete failed.'))),
        );
      }
    } else {
      setState(() => _deletingId = id);
    }
  }

  Future<void> _openLogModal() async {
    final weightCtrl = TextEditingController();
    var selectedDate = DateTime.now();
    String? modalError;
    bool busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 14,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    'LOG WEIGHT',
                    style: AppText.display(size: 22, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  Text('WEIGHT (KG) *', style: AppText.label),
                  const SizedBox(height: 6),
                  TextField(
                    controller: weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AppText.mono(size: 15),
                    decoration: const InputDecoration(hintText: 'e.g. 74.5'),
                  ),
                  const SizedBox(height: 16),
                  Text('DATE * (TODAY OR FUTURE ONLY)', style: AppText.label),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () async {
                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate.isBefore(today)
                            ? today
                            : selectedDate,
                        firstDate: today,
                        lastDate: today.add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.elevated,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF2A2A2A)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(dateStr, style: AppText.mono(size: 14)),
                          const Icon(
                            Icons.calendar_today,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Past dates are not allowed.',
                    style: AppText.body(size: 11, color: AppColors.textMuted),
                  ),
                  if (modalError != null) ...[
                    const SizedBox(height: 12),
                    ErrorBanner(message: modalError!),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              busy ? null : () => Navigator.of(ctx).pop(),
                          child: const Text('CANCEL'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final w =
                                      double.tryParse(weightCtrl.text.trim());
                                  if (w == null || w < 20 || w > 300) {
                                    setModalState(
                                      () => modalError =
                                          'Enter a valid weight between 20 and 300 kg.',
                                    );
                                    return;
                                  }
                                  setModalState(() {
                                    busy = true;
                                    modalError = null;
                                  });
                                  try {
                                    await ref
                                        .read(bodyMetricsProvider.notifier)
                                        .addLog(
                                          bodyWeightKg: w,
                                          logDate: dateStr,
                                        );
                                    if (ctx.mounted) Navigator.of(ctx).pop();
                                  } catch (e) {
                                    setModalState(() {
                                      busy = false;
                                      modalError = extractApiError(
                                        e,
                                        fallback: 'Failed to save.',
                                      );
                                    });
                                  }
                                },
                          child: Text(busy ? 'SAVING...' : 'LOG'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    weightCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(bodyMetricsProvider);

    return RefreshIndicator(
      color: AppColors.red,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(bodyMetricsProvider.notifier).refresh(),
      child: metricsAsync.when(
        loading: () => ListView(
          children: const [
            SizedBox(height: 160),
            Center(child: CircularProgressIndicator(color: AppColors.red)),
          ],
        ),
        error: (_, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const ErrorBanner(message: 'Failed to load body metrics.'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.read(bodyMetricsProvider.notifier).refresh(),
              child: const Text('RETRY'),
            ),
          ],
        ),
        data: (logs) {
          final weighted =
              logs.where((l) => l.bodyWeightKg != null).toList();
          final latest =
              weighted.isNotEmpty ? weighted.last.bodyWeightKg : null;
          final prev = weighted.length > 1
              ? weighted[weighted.length - 2].bodyWeightKg
              : null;
          final change =
              (latest != null && prev != null) ? (latest - prev) : null;
          final avg = weighted.isNotEmpty
              ? weighted.fold<double>(0, (s, l) => s + l.bodyWeightKg!) /
                  weighted.length
              : null;

          final changeColor = change == null
              ? AppColors.textPrimary
              : (change < 0 ? AppColors.success : AppColors.warning);

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BODY METRICS', style: AppText.pageTitle),
                        const SizedBox(height: 4),
                        Text(
                          'Weight tracking and progress — today or future dates only',
                          style: AppText.body(
                            size: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _openLogModal,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('LOG WEIGHT'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Stat Cards ──
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      label: 'CURRENT',
                      value: latest != null ? _fmtNum(latest) : '--',
                      sub: 'KG',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBox(
                      label: 'CHANGE',
                      value: change != null
                          ? '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}'
                          : '--',
                      valueColor: changeColor,
                      sub: 'KG VS PREV',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatBox(
                      label: 'AVERAGE',
                      value: avg != null ? avg.toStringAsFixed(1) : '--',
                      sub: 'KG',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Weight Trend Chart ──
              IndustrialCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('WEIGHT TREND', style: AppText.section),
                    const SizedBox(height: 18),
                    if (weighted.length < 2)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: Text(
                            'Log at least 2 entries to see the trend.',
                            style: AppText.body(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 220,
                        child: _WeightTrendChart(entries: weighted),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Log History ──
              IndustrialCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: AppColors.border),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('LOG HISTORY', style: AppText.section),
                          if (_deletingId != null)
                            Text(
                              'TAP DELETE AGAIN TO CONFIRM',
                              style: AppText.mono(
                                size: 10,
                                color: AppColors.warning,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (logs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No entries yet.',
                          style: AppText.body(color: AppColors.textMuted),
                        ),
                      )
                    else
                      for (final l in logs.reversed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.surfaceDark),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _formatLogDate(l.logDate),
                                  style: AppText.mono(
                                    size: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                l.bodyWeightKg != null
                                    ? '${_fmtNum(l.bodyWeightKg!)} KG'
                                    : '--',
                                style: AppText.mono(
                                  size: 14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () => _handleDelete(l.id),
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: _deletingId == l.id
                                      ? AppColors.red
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  String _formatLogDate(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw.toUpperCase();
    return DateFormat('d MMM yyyy').format(parsed).toUpperCase();
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color valueColor;

  const _StatBox({
    required this.label,
    required this.value,
    required this.sub,
    this.valueColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return IndustrialCard(
      crimsonAccentBar: true,
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.label.copyWith(fontSize: 10)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppText.display(
                size: 30,
                weight: FontWeight.w800,
                color: valueColor,
                height: 1.0,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(sub, style: AppText.mono(size: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _WeightTrendChart extends StatelessWidget {
  final List<BodyMetricEntry> entries;

  const _WeightTrendChart({required this.entries});

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < entries.length; i++) {
      final w = entries[i].bodyWeightKg!;
      minY = math.min(minY, w);
      maxY = math.max(maxY, w);
      spots.add(FlSpot(i.toDouble(), w));
    }

    return LineChart(
      LineChartData(
        minY: minY - 2,
        maxY: maxY + 2,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppColors.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              getTitlesWidget: (val, _) => Text(
                val.toStringAsFixed(0),
                style: AppText.mono(size: 10, color: AppColors.textDim),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: math.max(1, (entries.length / 4).ceilToDouble()),
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= entries.length) {
                  return const SizedBox.shrink();
                }
                final dt = DateTime.tryParse(entries[idx].logDate);
                final label = dt != null
                    ? DateFormat('d MMM').format(dt).toUpperCase()
                    : entries[idx].logDate;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: AppText.mono(size: 9, color: AppColors.textDim),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.elevated,
            getTooltipItems: (touchedSpots) => touchedSpots.map((s) {
              final idx = s.x.toInt();
              final date = (idx >= 0 && idx < entries.length)
                  ? entries[idx].logDate
                  : '';
              return LineTooltipItem(
                '$date\n${s.y.toStringAsFixed(1)} KG',
                AppText.mono(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.red,
                ),
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.red,
            barWidth: 2.5,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                radius: 4,
                color: AppColors.red,
                strokeWidth: 1.5,
                strokeColor: AppColors.bg,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.red.withValues(alpha: 0.22),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
