import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/leave_model.dart';
import '../../services/leave_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/status_badge.dart';

class LeavesScreen extends StatefulWidget {
  const LeavesScreen({super.key});

  @override
  State<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends State<LeavesScreen> {
  List<LeaveModel> _leaves = [];
  List<LeaveTypeModel> _leaveTypes = [];
  bool _isLoading = true;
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
      final service = context.read<LeaveService>();
      final results = await Future.wait([
        service.getLeaves(),
        service.getLeaveTypes(),
      ]);
      if (mounted) {
        setState(() {
          _leaves = results[0] as List<LeaveModel>;
          _leaveTypes = results[1] as List<LeaveTypeModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showApplyDialog() async {
    if (_leaveTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No leave types available')),
      );
      return;
    }

    int selectedTypeId = _leaveTypes.first.id;
    DateTime fromDate = DateTime.now().add(const Duration(days: 1));
    DateTime toDate = fromDate;
    bool isHalfDay = false;
    final reasonCtrl = TextEditingController();
    bool submitting = false;
    String? sheetError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final fmt = DateFormat('yyyy-MM-dd');
          return Padding(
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
                  'Apply for Leave',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  value: selectedTypeId,
                  decoration: const InputDecoration(labelText: 'Leave Type'),
                  items: _leaveTypes
                      .map((t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(t.name),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedTypeId = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today_outlined, size: 16),
                        label: Text('From: ${fmt.format(fromDate)}'),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: fromDate,
                            firstDate: DateTime.now(),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setModalState(() {
                              sheetError = null;
                              fromDate = picked;
                              if (toDate.isBefore(fromDate)) {
                                toDate = fromDate;
                              }
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today_outlined, size: 16),
                        label: Text('To: ${fmt.format(toDate)}'),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: toDate,
                            firstDate: fromDate,
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setModalState(() {
                              sheetError = null;
                              toDate = picked;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Half Day'),
                  value: isHalfDay,
                  onChanged: (v) => setModalState(() => isHalfDay = v),
                ),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Reason *',
                    hintText: 'Minimum 3 characters',
                  ),
                ),
                if (sheetError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: NexColors.danger.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: NexColors.danger.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: NexColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            sheetError!,
                            style: const TextStyle(
                              color: NexColors.danger,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          if (reasonCtrl.text.trim().length < 3) {
                            setModalState(() {
                              sheetError = 'Reason must be at least 3 characters.';
                            });
                            return;
                          }
                          setModalState(() {
                            submitting = true;
                            sheetError = null;
                          });
                          try {
                            await context.read<LeaveService>().applyLeave(
                                  leaveTypeId: selectedTypeId,
                                  fromDate: fmt.format(fromDate),
                                  toDate: fmt.format(toDate),
                                  isHalfDay: isHalfDay,
                                  reason: reasonCtrl.text.trim(),
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Leave application submitted'),
                                  backgroundColor: NexColors.success,
                                ),
                              );
                            }
                            _loadData();
                          } on ApiException catch (e) {
                            if (ctx.mounted) {
                              setModalState(() {
                                submitting = false;
                                sheetError = e.message;
                              });
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() {
                                submitting = false;
                                sheetError = 'Failed to apply leave. Please try again.';
                              });
                            }
                          }
                        },
                  child: submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Submit Leave'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _cancelLeave(int id) async {
    try {
      await context.read<LeaveService>().cancelLeave(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Leave cancelled'),
            backgroundColor: NexColors.success,
          ),
        );
      }
      _loadData();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leaves')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showApplyDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Apply Leave'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _loadData)
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: _leaves.isEmpty
                      ? ListView(
                          children: [
                            EmptyState(
                              icon: Icons.event_available_outlined,
                              title: 'No leave requests',
                              message:
                                  'Tap Apply Leave below to submit a new leave request.',
                              actionLabel: 'Apply Leave',
                              onAction: _showApplyDialog,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                          itemCount: _leaves.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final l = _leaves[i];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          l.leaveTypeName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                        StatusBadge(label: l.status),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${Formatters.date(l.fromDate)} → ${Formatters.date(l.toDate)} (${l.daysCount}d)',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(l.reason),
                                    if (l.canCancel) ...[
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: () => _cancelLeave(l.id),
                                          child: const Text(
                                            'Cancel Request',
                                            style: TextStyle(
                                                color: NexColors.danger),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
