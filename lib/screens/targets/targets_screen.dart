import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/field_ops_models.dart';
import '../../services/insights_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';

class TargetsScreen extends StatefulWidget {
  const TargetsScreen({super.key});

  @override
  State<TargetsScreen> createState() => _TargetsScreenState();
}

class _TargetsScreenState extends State<TargetsScreen> {
  String _period = '';
  List<TargetAchievementItem> _achievements = [];
  List<Map<String, dynamic>> _salesReport = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final svc = context.read<InsightsService>();
      final targetData = await svc.getCurrentTarget();
      List<Map<String, dynamic>> report = [];
      try {
        report = await svc.getSalesReport();
      } catch (_) {}

      if (mounted) {
        setState(() {
          _period = (targetData['period'] ?? '').toString();
          _achievements =
              targetData['achievements'] as List<TargetAchievementItem>;
          _salesReport = report;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Targets & Performance')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_period.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Current Period: $_period',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: NexColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      if (_achievements.isEmpty)
                        const EmptyState(
                          icon: Icons.track_changes_outlined,
                          title: 'No targets assigned',
                          message:
                              'Monthly revenue, order, and visit targets will appear here.',
                        )
                      else
                        ..._achievements.map((item) {
                          final progress = (item.percentage / 100).clamp(0.0, 1.0);
                          final isCurrency = item.unit.toUpperCase() == 'INR';
                          final achievedText = isCurrency
                              ? Formatters.compactCurrency(item.achieved)
                              : item.achieved.toStringAsFixed(0);
                          final targetText = isCurrency
                              ? Formatters.compactCurrency(item.target)
                              : item.target.toStringAsFixed(0);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          item.targetType,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                  fontWeight: FontWeight.w700),
                                        ),
                                        Text(
                                          '${item.percentage}%',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: item.percentage >= 80
                                                ? NexColors.success
                                                : NexColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 8,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '$achievedText achieved of $targetText',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      if (_salesReport.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Recent Sales Breakdown',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ..._salesReport.take(10).map((row) {
                          final label = (row['date'] ??
                                  row['period'] ??
                                  row['order_number'] ??
                                  'Entry')
                              .toString();
                          final amt = num.tryParse(
                                  '${row['totalSales'] ?? row['total_amount'] ?? row['grand_total'] ?? 0}') ??
                              0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                title: Text(label),
                                trailing: Text(
                                  Formatters.currency(amt),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
    );
  }
}
