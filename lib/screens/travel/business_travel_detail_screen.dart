import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/travel_expense_service.dart';
import '../../widgets/error_view.dart';

class BusinessTravelDetailScreen extends StatefulWidget {
  final int requestId;
  const BusinessTravelDetailScreen({super.key, required this.requestId});

  @override
  State<BusinessTravelDetailScreen> createState() => _BusinessTravelDetailScreenState();
}

class _BusinessTravelDetailScreenState extends State<BusinessTravelDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await context.read<TravelExpenseService>().getBusinessRequestDetail(widget.requestId);
      if (mounted) setState(() => _data = res);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openAddExpenseSheet() async {
    String category = 'Fare';
    String travelMode = 'Train';
    DateTime expenseDate = DateTime.now();
    DateTime checkIn = DateTime.now();
    DateTime checkOut = DateTime.now().add(const Duration(days: 1));
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final fromCtrl = TextEditingController();
    final toCtrl = TextEditingController();
    final hotelCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final otherCatCtrl = TextEditingController();
    String? receiptPath;
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Add Travel Expense', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category *'),
                  items: ['Fare', 'Boarding', 'Lodging', 'Other']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setS(() => category = v ?? 'Fare'),
                ),
                const SizedBox(height: 10),
                if (category == 'Fare') ...[
                  Row(children: [
                    Expanded(child: TextField(controller: fromCtrl, decoration: const InputDecoration(labelText: 'From'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: toCtrl, decoration: const InputDecoration(labelText: 'To'))),
                  ]),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: travelMode,
                    decoration: const InputDecoration(labelText: 'Travel Mode'),
                    items: ['Bus', 'Train', 'Flight', 'Cab'].map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                    onChanged: (v) => setS(() => travelMode = v ?? 'Train'),
                  ),
                  const SizedBox(height: 10),
                ],
                if (category == 'Lodging') ...[
                  TextField(controller: hotelCtrl, decoration: const InputDecoration(labelText: 'Hotel Name')),
                  const SizedBox(height: 10),
                  TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location')),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final p = await showDatePicker(context: ctx, initialDate: checkIn, firstDate: DateTime(2024), lastDate: DateTime(2030));
                          if (p != null) setS(() => checkIn = p);
                        },
                        child: Text('In: ${DateFormat('dd MMM').format(checkIn)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final p = await showDatePicker(context: ctx, initialDate: checkOut, firstDate: checkIn, lastDate: DateTime(2030));
                          if (p != null) setS(() => checkOut = p);
                        },
                        child: Text('Out: ${DateFormat('dd MMM').format(checkOut)}'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                ],
                if (category == 'Other') ...[
                  TextField(controller: otherCatCtrl, decoration: const InputDecoration(labelText: 'Other Expense Type')),
                  const SizedBox(height: 10),
                ],
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(context: ctx, initialDate: expenseDate, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 7)));
                    if (p != null) setS(() => expenseDate = p);
                  },
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text('Expense Date: ${DateFormat('dd MMM yyyy').format(expenseDate)}'),
                ),
                const SizedBox(height: 10),
                TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₹) *')),
                const SizedBox(height: 10),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
                    if (file != null) setS(() => receiptPath = file.path);
                  },
                  icon: Icon(receiptPath == null ? Icons.attach_file : Icons.check_circle, color: receiptPath == null ? null : NexColors.success),
                  label: Text(receiptPath == null ? 'Attach Receipt Photo' : 'Receipt Attached'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (amt <= 0) {
                            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Enter a valid amount > 0')));
                            return;
                          }
                          setS(() => submitting = true);
                          try {
                            await context.read<TravelExpenseService>().addBusinessExpense(
                              widget.requestId,
                              {
                                'category': category,
                                'expense_date': DateFormat('yyyy-MM-dd').format(expenseDate),
                                'amount': amt,
                                'description': descCtrl.text.trim(),
                                if (category == 'Fare') 'from_location': fromCtrl.text.trim(),
                                if (category == 'Fare') 'to_location': toCtrl.text.trim(),
                                if (category == 'Fare') 'travel_mode': travelMode,
                                if (category == 'Lodging') 'hotel_name': hotelCtrl.text.trim(),
                                if (category == 'Lodging') 'location': locCtrl.text.trim(),
                                if (category == 'Lodging') 'check_in_date': DateFormat('yyyy-MM-dd').format(checkIn),
                                if (category == 'Lodging') 'check_out_date': DateFormat('yyyy-MM-dd').format(checkOut),
                                if (category == 'Other') 'other_category': otherCatCtrl.text.trim(),
                              },
                              receiptFilePath: receiptPath,
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense claim submitted')));
                              _load();
                            }
                          } on ApiException catch (e) {
                            setS(() => submitting = false);
                            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                          }
                        },
                  child: Text(submitting ? 'Submitting...' : 'Submit Expense'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _cancelRequest() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Travel Request'),
        content: const Text('Are you sure you want to cancel this travel request?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: NexColors.danger), onPressed: () => Navigator.pop(ctx, true), child: const Text('Cancel Request')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<TravelExpenseService>().cancelBusinessRequest(widget.requestId, 'Cancelled by employee');
      _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = '${_data?['status'] ?? ''}';
    final canAddExpense = st == 'Approved' || st == 'Completed';
    final catTotals = Map<String, dynamic>.from(_data?['categoryTotals'] ?? {});
    final expenses = List<Map<String, dynamic>>.from(_data?['expenses'] ?? []);

    return Scaffold(
      appBar: AppBar(title: Text('${_data?['request_number'] ?? 'Travel Details'}')),
      floatingActionButton: canAddExpense
          ? FloatingActionButton.extended(
              onPressed: _openAddExpenseSheet,
              icon: const Icon(Icons.add),
              label: const Text('Add Expense'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${_data?['from_location']} → ${_data?['to_location']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text('Status: $st • ${_data?['travel_days']} day(s)'),
                            Text('Purpose: ${_data?['purpose']}'),
                            const Divider(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _amt('Claimed', _data?['claimed_amount']),
                                _amt('Approved', _data?['approved_amount'], color: NexColors.success),
                                _amt('Paid', _data?['paid_amount'], color: NexColors.primary),
                              ],
                            ),
                            if (st == 'Pending' || st == 'Approved') ...[
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _cancelRequest,
                                style: OutlinedButton.styleFrom(foregroundColor: NexColors.danger),
                                child: const Text('Cancel Request'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Category Totals', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.3,
                      children: ['Fare', 'Boarding', 'Lodging', 'Other']
                          .map((c) => Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(c, style: const TextStyle(fontSize: 12)),
                                      Text(Formatters.currency(Formatters.toDouble(catTotals[c])), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    Text('Submitted Expenses (${expenses.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    if (expenses.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(canAddExpense
                              ? 'Tap "Add Expense" to submit Fare, Boarding, Lodging, or Other claims.'
                              : 'Expenses can be submitted after admin approves this travel request.'),
                        ),
                      )
                    else
                      ...expenses.map((ex) => Card(
                            child: ListTile(
                              title: Text('${ex['category']} • ${Formatters.currency(Formatters.toDouble(ex['amount']))}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text('${'${ex['expense_date']}'.split('T').first} • ${ex['description'] ?? ex['hotel_name'] ?? ''}'),
                              trailing: Text('${ex['status']}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                            ),
                          )),
                  ],
                ),
    );
  }

  Widget _amt(String label, dynamic val, {Color? color}) => Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5)),
          Text(Formatters.currency(Formatters.toDouble(val)), style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        ],
      );
}
