import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_helper.dart';
import '../../models/attendance_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/insights_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/status_badge.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  AttendanceModel? _today;
  List<AttendanceModel> _history = [];
  bool _isLoading = true;
  bool _actionLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final service = context.read<AttendanceService>();
      final results = await Future.wait([
        service.getTodayAttendance(),
        service.getHistory(),
      ]);
      if (mounted) {
        setState(() {
          _today = results[0] as AttendanceModel?;
          _history = results[1] as List<AttendanceModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleCheckInOut() async {
    setState(() => _actionLoading = true);
    try {
      final geo = await LocationHelper.getCurrentLocation();
      if (!mounted) return;
      final service = context.read<AttendanceService>();
      final isCheckedIn = _today?.isCheckedIn == true;

      if (!isCheckedIn) {
        await service.checkIn(
          latitude: geo.latitude,
          longitude: geo.longitude,
          address: 'Field GPS Check-In',
        );
      } else {
        await service.checkOut(
          latitude: geo.latitude,
          longitude: geo.longitude,
          address: 'Field GPS Check-Out',
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isCheckedIn ? 'Checked out successfully' : 'Checked in successfully',
            ),
            backgroundColor: NexColors.success,
          ),
        );
      }
      await _loadData();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _showCorrectionDialog() async {
    final empId = context.read<AuthProvider>().employee?.id;
    if (empId == null) return;

    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final inCtrl = TextEditingController(text: '$dateStr 09:00:00');
    final outCtrl = TextEditingController(text: '$dateStr 18:00:00');
    final reasonCtrl = TextEditingController();
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Request Attendance Correction',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: inCtrl,
                decoration:
                    const InputDecoration(labelText: 'Requested Check-In'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: outCtrl,
                decoration:
                    const InputDecoration(labelText: 'Requested Check-Out'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Reason *'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: submitting
                    ? null
                    : () async {
                        if (reasonCtrl.text.trim().length < 3) return;
                        setModalState(() => submitting = true);
                        try {
                          await context.read<InsightsService>().submitCorrection(
                                employeeId: empId,
                                attendanceDate: dateStr,
                                requestedCheckIn: inCtrl.text.trim(),
                                requestedCheckOut: outCtrl.text.trim(),
                                reason: reasonCtrl.text.trim(),
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Correction request submitted'),
                                backgroundColor: NexColors.success,
                              ),
                            );
                          }
                        } on ApiException catch (e) {
                          setModalState(() => submitting = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.message),
                                backgroundColor: NexColors.danger,
                              ),
                            );
                          }
                        }
                      },
                child: Text(submitting ? 'Submitting...' : 'Submit Request'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCheckedIn = _today?.isCheckedIn == true;
    final isCheckedOut = _today?.isCheckedOut == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance & Logs'),
        actions: [
          IconButton(
            tooltip: 'Request Correction',
            icon: const Icon(Icons.edit_calendar_outlined),
            onPressed: _showCorrectionDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _loadData)
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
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
                                    'Today',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  StatusBadge(
                                    label: isCheckedOut
                                        ? 'Completed'
                                        : (isCheckedIn
                                            ? 'Checked In'
                                            : 'Pending'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _TimeBlock(
                                      label: 'Check In',
                                      value: Formatters.time(_today?.checkInTime),
                                    ),
                                  ),
                                  Expanded(
                                    child: _TimeBlock(
                                      label: 'Check Out',
                                      value:
                                          Formatters.time(_today?.checkOutTime),
                                    ),
                                  ),
                                  Expanded(
                                    child: _TimeBlock(
                                      label: 'Hours',
                                      value:
                                          '${(_today?.workHours ?? 0).toStringAsFixed(1)}h',
                                    ),
                                  ),
                                ],
                              ),
                              if (!isCheckedOut) ...[
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  onPressed:
                                      _actionLoading ? null : _toggleCheckInOut,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isCheckedIn
                                        ? NexColors.warning
                                        : NexColors.primary,
                                  ),
                                  icon: _actionLoading
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Icon(
                                          isCheckedIn
                                              ? Icons.logout_rounded
                                              : Icons.login_rounded,
                                        ),
                                  label: Text(
                                    isCheckedIn ? 'Check Out Now' : 'Check In Now',
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Recent Attendance History',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_history.isEmpty)
                        const EmptyState(
                          icon: Icons.history_rounded,
                          title: 'No attendance records',
                          message:
                              'Your daily check-in and check-out logs will appear here.',
                        )
                      else
                        ..._history.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: ListTile(
                                title: Text(
                                  Formatters.date(item.attendanceDate),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  'In: ${Formatters.time(item.checkInTime)}  •  Out: ${Formatters.time(item.checkOutTime)}',
                                ),
                                trailing: StatusBadge(label: item.status),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  final String label;
  final String value;

  const _TimeBlock({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
