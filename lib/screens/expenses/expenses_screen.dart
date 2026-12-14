import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/field_ops_models.dart';
import '../../providers/auth_provider.dart';
import '../../services/insights_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/status_badge.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  List<ExpenseModel> _expenses = [];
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
      final empId = context.read<AuthProvider>().employee?.id;
      final list =
          await context.read<InsightsService>().getExpenses(employeeId: empId);
      if (mounted) setState(() => _expenses = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showSubmitDialog() async {
    final empId = context.read<AuthProvider>().employee?.id;
    if (empId == null) return;

    const categories = ['Fuel & Travel', 'Meals', 'Accommodation', 'Other'];
    String category = categories.first;
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String? receiptPath;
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
                'Submit Expense Claim',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => category = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount (₹) *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Description *'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picker = ImagePicker();
                  final file = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 75,
                  );
                  if (file != null) {
                    setModalState(() => receiptPath = file.path);
                  }
                },
                icon: const Icon(Icons.receipt_outlined, size: 18),
                label: Text(
                  receiptPath == null
                      ? 'Attach Receipt Photo (Optional)'
                      : 'Receipt Attached',
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: submitting
                    ? null
                    : () async {
                        final amount = double.tryParse(amountCtrl.text.trim());
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Enter a valid amount')),
                          );
                          return;
                        }
                        if (descCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Description is required')),
                          );
                          return;
                        }
                        setModalState(() => submitting = true);
                        try {
                          final svc = context.read<InsightsService>();
                          String? uploadedUrl;
                          if (receiptPath != null) {
                            uploadedUrl = await svc.uploadImage(receiptPath!);
                          }
                          await svc.createExpense(
                            employeeId: empId,
                            category: category,
                            amount: amount,
                            expenseDate:
                                DateFormat('yyyy-MM-dd').format(DateTime.now()),
                            description: descCtrl.text,
                            receiptUrl: uploadedUrl,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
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
                child: Text(submitting ? 'Submitting...' : 'Submit Claim'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Expense Claims')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showSubmitDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Claim'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _expenses.isEmpty
                      ? ListView(
                          children: [
                            EmptyState(
                              icon: Icons.account_balance_wallet_outlined,
                              title: 'No expense claims',
                              message:
                                  'Submit travel, fuel, or meal claims with receipt photos.',
                              actionLabel: 'New Claim',
                              onAction: _showSubmitDialog,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                          itemCount: _expenses.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final e = _expenses[i];
                            return Card(
                              child: ListTile(
                                title: Text(
                                  '${e.category} • ${Formatters.currency(e.amount)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                  '${Formatters.date(e.expenseDate)}\n${e.description}',
                                ),
                                isThreeLine: true,
                                trailing: StatusBadge(label: e.status),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
