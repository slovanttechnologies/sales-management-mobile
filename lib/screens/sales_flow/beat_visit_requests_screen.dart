import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/location_helper.dart';
import '../../services/sales_flow_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/skeleton_loader.dart';
import 'active_beat_screen.dart';

class BeatVisitRequestsScreen extends StatefulWidget {
  final int refreshSignal;

  const BeatVisitRequestsScreen({super.key, this.refreshSignal = 0});

  @override
  State<BeatVisitRequestsScreen> createState() => _BeatVisitRequestsScreenState();
}

class _BeatVisitRequestsScreenState extends State<BeatVisitRequestsScreen> {
  final _statuses = ['All', 'Pending', 'Approved', 'In Progress', 'Completed', 'Rejected', 'Cancelled'];
  String _selectedStatus = 'All';
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _allMonths = false;
  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;
  int? _busyRequestId;
  String? _busyAction;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant BeatVisitRequestsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final monthParam = _allMonths ? null : DateFormat('yyyy-MM').format(_selectedMonth);
      final list = await context.read<SalesFlowService>().getMyRequests(
            status: _selectedStatus,
            month: monthParam,
          );
      if (mounted) setState(() => _requests = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Pending':
        return NexColors.warning;
      case 'Approved':
        return NexColors.primary;
      case 'In Progress':
        return NexColors.info;
      case 'Completed':
        return NexColors.success;
      default:
        return NexColors.danger;
    }
  }

  Future<void> _openCreateRequestSheet() async {
    List<Map<String, dynamic>> assignments = [];
    try {
      assignments = await context.read<SalesFlowService>().getMyAssignments();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }

    if (!mounted) return;
    if (assignments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No distributors assigned to you yet. Contact admin.')),
      );
      return;
    }

    int selectedDistId = assignments.first['id'] as int;
    List beats = (assignments.first['beats'] as List?) ?? [];
    int? selectedBeatId = beats.isNotEmpty ? beats.first['id'] as int : null;
    DateTime visitDate = DateTime.now();
    final notesCtrl = TextEditingController();
    bool submitting = false;
    String? sheetError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentDist = assignments.firstWhere(
            (d) => d['id'] == selectedDistId,
            orElse: () => assignments.first,
          );
          final distBeats = (currentDist['beats'] as List?) ?? [];

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Request Beat Visit',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: selectedDistId,
                    decoration: const InputDecoration(labelText: 'Distributor *'),
                    items: assignments
                        .map((d) => DropdownMenuItem<int>(
                              value: d['id'] as int,
                              child: Text('${d['name']}'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      final nd = assignments.firstWhere((d) => d['id'] == val);
                      final nb = (nd['beats'] as List?) ?? [];
                      setSheetState(() {
                        selectedDistId = val;
                        selectedBeatId = nb.isNotEmpty ? nb.first['id'] as int : null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedBeatId,
                    decoration: const InputDecoration(labelText: 'Beat / Area *'),
                    items: distBeats
                        .map((b) => DropdownMenuItem<int>(
                              value: b['id'] as int,
                              child: Text('${b['name']} (${b['retailer_count'] ?? 0} retailers)'),
                            ))
                        .toList(),
                    onChanged: (val) => setSheetState(() => selectedBeatId = val),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: visitDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 60)),
                      );
                      if (picked != null) setSheetState(() => visitDate = picked);
                    },
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text('Visit Date: ${DateFormat('dd MMM yyyy').format(visitDate)}'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText: 'Planned focus or collection notes',
                    ),
                    maxLines: 2,
                  ),
                  if (sheetError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: NexColors.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: NexColors.danger.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline, color: NexColors.danger, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sheetError!,
                              style: const TextStyle(fontSize: 12.5, color: NexColors.danger),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: submitting || selectedBeatId == null
                        ? null
                        : () async {
                            setSheetState(() {
                              submitting = true;
                              sheetError = null;
                            });
                            try {
                              await context.read<SalesFlowService>().createRequest(
                                    distributorId: selectedDistId,
                                    beatId: selectedBeatId!,
                                    visitDate: DateFormat('yyyy-MM-dd').format(visitDate),
                                    notes: notesCtrl.text,
                                  );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Beat visit request submitted for approval')),
                              );
                              _load();
                            } on ApiException catch (e) {
                              setSheetState(() {
                                submitting = false;
                                sheetError = e.message;
                              });
                            } catch (e) {
                              setSheetState(() {
                                submitting = false;
                                sheetError = e.toString();
                              });
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Submit Request'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showErrorAlert(
    String title,
    String message, {
    int? activeRequestId,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.error_outline, color: NexColors.danger, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Text(message, style: const TextStyle(fontSize: 13.5, height: 1.4)),
        actions: [
          if (activeRequestId != null)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ActiveBeatScreen(requestId: activeRequestId),
                  ),
                );
                _load();
              },
              child: const Text('Enter Active Beat'),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NexColors.danger),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _startVisit(Map<String, dynamic> req) async {
    if (_busyRequestId != null) return;
    final id = req['id'] as int;
    setState(() {
      _busyRequestId = id;
      _busyAction = 'start';
    });
    try {
      double? lat;
      double? lng;
      try {
        final pos = await LocationHelper.getCurrentLocation();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (_) {}

      await context.read<SalesFlowService>().startBeatVisit(
            id,
            latitude: lat,
            longitude: lng,
          );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveBeatScreen(requestId: id),
        ),
      );
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        final active = _requests.where((x) => x['status'] == 'In Progress').toList();
        final activeId = active.isNotEmpty ? active.first['id'] as int : null;
        _showErrorAlert(
          'Cannot Start Beat Visit',
          e.message,
          activeRequestId: e.message.toLowerCase().contains('active beat visit') ? activeId : null,
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorAlert('Cannot Start Beat Visit', e.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyRequestId = null;
          _busyAction = null;
        });
      }
    }
  }

  Future<void> _cancelVisit(Map<String, dynamic> req) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Beat Visit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cancel "${req['beat_name']}" visit request?'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Cancellation Reason',
                hintText: 'e.g. Route rescheduled',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NexColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Visit'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final id = req['id'] as int;
    setState(() {
      _busyRequestId = id;
      _busyAction = 'cancel';
    });
    try {
      await context.read<SalesFlowService>().cancelRequest(
            id,
            reasonCtrl.text.trim().isEmpty ? 'Cancelled by sales officer' : reasonCtrl.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Beat visit cancelled')));
      _load();
    } on ApiException catch (e) {
      if (mounted) _showErrorAlert('Cannot Cancel Visit', e.message);
    } catch (e) {
      if (mounted) _showErrorAlert('Cannot Cancel Visit', e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busyRequestId = null;
          _busyAction = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beat Visits & Requests')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateRequestSheet,
        icon: const Icon(Icons.add),
        label: const Text('Request Visit'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous Month',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() {
                      _allMonths = false;
                      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
                    });
                    _load();
                  },
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _allMonths = false;
                        _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
                      });
                      _load();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
                      decoration: BoxDecoration(
                        color: !_allMonths
                            ? NexColors.primary.withValues(alpha: 0.14)
                            : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: !_allMonths
                              ? NexColors.primary.withValues(alpha: 0.45)
                              : Theme.of(context).dividerColor,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 15,
                            color: !_allMonths ? NexColors.primary : null,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _allMonths
                                ? 'All Months'
                                : DateFormat('MMMM yyyy').format(_selectedMonth),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: !_allMonths ? NexColors.primary : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next Month',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() {
                      _allMonths = false;
                      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
                    });
                    _load();
                  },
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                const SizedBox(width: 4),
                ChoiceChip(
                  label: const Text('All'),
                  selected: _allMonths,
                  onSelected: (sel) {
                    setState(() => _allMonths = sel);
                    _load();
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: _statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final st = _statuses[i];
                final sel = st == _selectedStatus;
                return ChoiceChip(
                  label: Text(st),
                  selected: sel,
                  onSelected: (_) {
                    setState(() => _selectedStatus = st);
                    _load();
                  },
                );
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const SkeletonList()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _load)
                    : _requests.isEmpty
                        ? EmptyState(
                            icon: Icons.route_outlined,
                            title: 'No beat visit requests',
                            message: 'Tap "Request Visit" to request access to an assigned beat.',
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                              itemCount: _requests.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final r = _requests[i];
                                final reqId = r['id'] as int;
                                final isCardBusy = _busyRequestId == reqId;
                                final isStartingThis = isCardBusy && _busyAction == 'start';
                                final isCancellingThis = isCardBusy && _busyAction == 'cancel';
                                final st = (r['status'] ?? 'Pending').toString();
                                final color = _statusColor(st);
                                final visitDate = (r['requested_visit_date'] ?? '').toString().split('T').first;

                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${r['beat_name'] ?? ''}',
                                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: color.withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(color: color.withValues(alpha: 0.35)),
                                              ),
                                              child: Text(
                                                st,
                                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${r['distributor_name']} • $visitDate',
                                          style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${r['request_number']} • ${r['retailers_visited'] ?? 0}/${r['total_retailers'] ?? 0} retailers visited',
                                          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                        ),
                                        if (r['rejection_reason'] != null && '${r['rejection_reason']}'.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text('Rejected: ${r['rejection_reason']}', style: const TextStyle(fontSize: 12, color: NexColors.danger)),
                                        ],
                                        if (r['cancellation_reason'] != null && '${r['cancellation_reason']}'.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text('Cancelled: ${r['cancellation_reason']}', style: const TextStyle(fontSize: 12, color: NexColors.danger)),
                                        ],
                                        if (st == 'Approved' && r['can_start_visit'] != true) ...[
                                          const SizedBox(height: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: (r['already_visited_today'] == true ? NexColors.success : NexColors.warning).withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: (r['already_visited_today'] == true ? NexColors.success : NexColors.warning).withValues(alpha: 0.35),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  r['already_visited_today'] == true
                                                      ? Icons.check_circle_outline
                                                      : Icons.event_available_outlined,
                                                  size: 15,
                                                  color: r['already_visited_today'] == true ? NexColors.success : NexColors.warning,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    r['already_visited_today'] == true
                                                        ? 'Beat already completed today'
                                                        : 'Scheduled for $visitDate — Start Visit is enabled on visit date only',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w600,
                                                      color: r['already_visited_today'] == true ? NexColors.success : NexColors.warning,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                        if (st == 'Approved' || st == 'Pending' || st == 'In Progress') ...[
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              if (st == 'Approved' && r['can_start_visit'] == true)
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    onPressed: isCardBusy ? null : () => _startVisit(r),
                                                    icon: isStartingThis
                                                        ? const SizedBox(
                                                            width: 16,
                                                            height: 16,
                                                            child: CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color: Colors.white,
                                                            ),
                                                          )
                                                        : const Icon(Icons.play_arrow, size: 18),
                                                    label: Text(isStartingThis ? 'Starting...' : 'Start Visit'),
                                                  ),
                                                ),
                                              if (st == 'In Progress')
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    onPressed: () async {
                                                      await Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (_) => ActiveBeatScreen(requestId: reqId),
                                                        ),
                                                      );
                                                      _load();
                                                    },
                                                    icon: const Icon(Icons.storefront, size: 18),
                                                    label: const Text('Enter Beat'),
                                                  ),
                                                ),
                                              if (st == 'Approved' || st == 'Pending') ...[
                                                if (st == 'Approved' && r['can_start_visit'] == true) const SizedBox(width: 8),
                                                Expanded(
                                                  child: OutlinedButton(
                                                    onPressed: isCardBusy ? null : () => _cancelVisit(r),
                                                    style: OutlinedButton.styleFrom(foregroundColor: NexColors.danger),
                                                    child: Text(isCancellingThis ? 'Cancelling...' : 'Cancel Visit'),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
