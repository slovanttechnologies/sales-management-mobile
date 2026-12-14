import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/travel_expense_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/skeleton_loader.dart';
import 'business_travel_detail_screen.dart';

class TravelHubScreen extends StatefulWidget {
  const TravelHubScreen({super.key});

  @override
  State<TravelHubScreen> createState() => _TravelHubScreenState();
}

class _TravelHubScreenState extends State<TravelHubScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Map<String, dynamic>? _localSummary;
  List<Map<String, dynamic>> _localHistory = [];
  List<Map<String, dynamic>> _businessReqs = [];
  bool _loadingLocal = true;
  bool _loadingBiz = true;
  bool _syncing = false;
  String? _errorLocal;
  String? _errorBiz;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
    _loadLocal();
    _loadBusiness();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadLocal() async {
    setState(() {
      _loadingLocal = true;
      _errorLocal = null;
    });
    try {
      final svc = context.read<TravelExpenseService>();
      final results = await Future.wait([svc.getMyLocalSummary(), svc.getMyLocalHistory()]);
      if (mounted) {
        setState(() {
          _localSummary = results[0] as Map<String, dynamic>;
          _localHistory = results[1] as List<Map<String, dynamic>>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorLocal = e.message);
    } finally {
      if (mounted) setState(() => _loadingLocal = false);
    }
  }

  Future<void> _syncLocal() async {
    setState(() => _syncing = true);
    try {
      await context.read<TravelExpenseService>().syncMyLocalTravel();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily local travel allowance synced for admin review')),
      );
      _loadLocal();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _loadBusiness() async {
    setState(() {
      _loadingBiz = true;
      _errorBiz = null;
    });
    try {
      final list = await context.read<TravelExpenseService>().getMyBusinessRequests();
      if (mounted) setState(() => _businessReqs = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorBiz = e.message);
    } finally {
      if (mounted) setState(() => _loadingBiz = false);
    }
  }

  Future<void> _openRequestTravelSheet() async {
    final fromCtrl = TextEditingController();
    final toCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();
    final expCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime startDate = DateTime.now().add(const Duration(days: 1));
    DateTime endDate = DateTime.now().add(const Duration(days: 2));
    bool submitting = false;
    String? sheetError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final days = endDate.difference(startDate).inDays + 1;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Request Business Travel', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(controller: fromCtrl, decoration: const InputDecoration(labelText: 'From Location *', hintText: 'e.g. Chennai')),
                  const SizedBox(height: 10),
                  TextField(controller: toCtrl, decoration: const InputDecoration(labelText: 'To Location *', hintText: 'e.g. Madurai')),
                  const SizedBox(height: 10),
                  TextField(controller: purposeCtrl, decoration: const InputDecoration(labelText: 'Travel Purpose *'), maxLines: 2),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final p = await showDatePicker(context: ctx, initialDate: startDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 180)));
                            if (p != null) {
                              setS(() {
                                startDate = p;
                                if (endDate.isBefore(p)) endDate = p;
                              });
                            }
                          },
                          child: Text('From: ${DateFormat('dd MMM').format(startDate)}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final p = await showDatePicker(context: ctx, initialDate: endDate, firstDate: startDate, lastDate: DateTime.now().add(const Duration(days: 180)));
                            if (p != null) setS(() => endDate = p);
                          },
                          child: Text('To: ${DateFormat('dd MMM').format(endDate)}'),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('Travel Days: $days day(s)', style: const TextStyle(fontSize: 12, color: NexColors.primary)),
                  ),
                  TextField(controller: expCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Expected Expense (₹)')),
                  const SizedBox(height: 10),
                  TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Additional Notes')),
                  if (sheetError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: NexColors.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: NexColors.danger.withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: NexColors.danger, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(sheetError!, style: const TextStyle(fontSize: 12.5, color: NexColors.danger))),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (fromCtrl.text.trim().isEmpty || toCtrl.text.trim().isEmpty || purposeCtrl.text.trim().isEmpty) {
                              setS(() => sheetError = 'Please fill From, To, and Purpose.');
                              return;
                            }
                            setS(() {
                              submitting = true;
                              sheetError = null;
                            });
                            try {
                              await context.read<TravelExpenseService>().createBusinessRequest({
                                'from_location': fromCtrl.text.trim(),
                                'to_location': toCtrl.text.trim(),
                                'purpose': purposeCtrl.text.trim(),
                                'start_date': DateFormat('yyyy-MM-dd').format(startDate),
                                'end_date': DateFormat('yyyy-MM-dd').format(endDate),
                                'expected_expense': double.tryParse(expCtrl.text.trim()) ?? 0,
                                'notes': notesCtrl.text.trim(),
                              });
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Travel request sent for admin approval')));
                                _loadBusiness();
                              }
                            } on ApiException catch (e) {
                              setS(() {
                                submitting = false;
                                sheetError = e.message;
                              });
                            }
                          },
                    child: Text(submitting ? 'Submitting...' : 'Submit Travel Request'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'Approved':
      case 'Completed':
      case 'Paid':
        return NexColors.success;
      case 'Pending':
        return NexColors.warning;
      default:
        return NexColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Travel & Allowance'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [Tab(text: 'Local Travel'), Tab(text: 'Business Travel')],
        ),
      ),
      floatingActionButton: _tabs.index == 1
          ? FloatingActionButton.extended(
              onPressed: _openRequestTravelSheet,
              icon: const Icon(Icons.flight_takeoff),
              label: const Text('Request Travel'),
            )
          : null,
      body: TabBarView(
        controller: _tabs,
        children: [
          // TAB 1: LOCAL TRAVEL
          _loadingLocal
              ? const SkeletonList()
              : _errorLocal != null
                  ? ErrorView(message: _errorLocal!, onRetry: _loadLocal)
                  : RefreshIndicator(
                      onRefresh: _loadLocal,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Today's Local Travel Summary", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      _metric('Distance', '${_localSummary?['totalGpsKm'] ?? 0} km'),
                                      _metric('Stores', '${_localSummary?['storesVisited'] ?? 0}'),
                                      _metric('Rate', '₹${_localSummary?['applicableRatePerKm'] ?? 0}/km'),
                                    ],
                                  ),
                                  const Divider(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Estimated Daily Allowance', style: TextStyle(fontSize: 12)),
                                          Text(
                                            Formatters.currency(Formatters.toDouble(_localSummary?['calculatedAllowance'])),
                                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: NexColors.success),
                                          ),
                                          Text(
                                            'Tier: ${_localSummary?['performanceTier'] ?? 'Standard'}',
                                            style: const TextStyle(fontSize: 11.5, color: NexColors.info),
                                          ),
                                        ],
                                      ),
                                      ElevatedButton(
                                        onPressed: _syncing ? null : _syncLocal,
                                        child: Text(_syncing ? 'Syncing...' : 'Sync Claim'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text("Today's Check-in Route (Auto GPS)", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          if (((_localSummary?['visitedStores'] as List?) ?? []).isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(14),
                                child: Text('Check in at retailers during a beat visit — distance between stops is calculated automatically.'),
                              ),
                            )
                          else
                            Card(
                              child: Column(
                                children: ((_localSummary?['visitedStores'] as List?) ?? []).map((raw) {
                                  final s = Map<String, dynamic>.from(raw as Map);
                                  final stopNo = s['stopNumber'] ?? '-';
                                  final segKm = Formatters.toDouble(s['distanceFromPrevKm']);
                                  final cumKm = Formatters.toDouble(s['cumulativeKm']);
                                  final fromStore = s['fromStore'];
                                  return ListTile(
                                    leading: CircleAvatar(
                                      radius: 15,
                                      backgroundColor: NexColors.primary.withValues(alpha: 0.16),
                                      child: Text('$stopNo', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: NexColors.primary)),
                                    ),
                                    title: Text('${s['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                                    subtitle: Text(
                                      fromStore != null
                                          ? 'From $fromStore • +${segKm.toStringAsFixed(2)} km (Total: ${cumKm.toStringAsFixed(2)} km)'
                                          : 'Start point • GPS captured on check-in',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    trailing: fromStore != null
                                        ? Text(
                                            '+${segKm.toStringAsFixed(2)} km',
                                            style: const TextStyle(fontWeight: FontWeight.w700, color: NexColors.success, fontSize: 12.5),
                                          )
                                        : const Text('Start', style: TextStyle(fontSize: 11.5, color: NexColors.info, fontWeight: FontWeight.w600)),
                                  );
                                }).toList(),
                              ),
                            ),
                          const SizedBox(height: 14),
                          const Text('Daily Travel History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          if (_localHistory.isEmpty)
                            const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('No daily travel claims submitted yet.')))
                          else
                            ..._localHistory.map((h) {
                              final st = '${h['status']}';
                              return Card(
                                child: ListTile(
                                  title: Text('${'${h['travel_date']}'.split('T').first} • ${h['total_gps_km']} km'),
                                  subtitle: Text('${h['stores_visited']} stores • ₹${h['rate_per_km_snapshot']}/km • ${h['performance_tier']}'),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(Formatters.currency(Formatters.toDouble(h['calculated_allowance'])), style: const TextStyle(fontWeight: FontWeight.w700)),
                                      Text(st, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _statusColor(st))),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),

          // TAB 2: BUSINESS TRAVEL
          _loadingBiz
              ? const SkeletonList()
              : _errorBiz != null
                  ? ErrorView(message: _errorBiz!, onRetry: _loadBusiness)
                  : _businessReqs.isEmpty
                      ? const EmptyState(
                          icon: Icons.flight_outlined,
                          title: 'No business travel requests',
                          message: 'Tap "Request Travel" to submit an outstation travel request.',
                        )
                      : RefreshIndicator(
                          onRefresh: _loadBusiness,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                            itemCount: _businessReqs.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final r = _businessReqs[i];
                              final st = '${r['status']}';
                              final color = _statusColor(st);
                              return Card(
                                child: ListTile(
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => BusinessTravelDetailScreen(requestId: r['id'] as int),
                                      ),
                                    );
                                    _loadBusiness();
                                  },
                                  title: Text('${r['from_location']} → ${r['to_location']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text('${'${r['start_date']}'.split('T').first} to ${'${r['end_date']}'.split('T').first} • ${r['travel_days']}d\nClaimed: ${Formatters.currency(Formatters.toDouble(r['claimed_amount']))}'),
                                  isThreeLine: true,
                                  trailing: Chip(
                                    label: Text(st, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ],
      ),
    );
  }

  Widget _metric(String label, String val) => Column(
        children: [
          Text(val, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          Text(label, style: const TextStyle(fontSize: 11.5)),
        ],
      );
}
