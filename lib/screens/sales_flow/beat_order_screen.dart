import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_helper.dart';
import '../../services/sales_flow_service.dart';

class BeatOrderScreen extends StatefulWidget {
  final int requestId;
  final Map<String, dynamic> retailer;
  final List<Map<String, dynamic>> products;
  final List<Map<String, dynamic>> distributors;
  final int? initialDistributorId;

  const BeatOrderScreen({
    super.key,
    required this.requestId,
    required this.retailer,
    required this.products,
    this.distributors = const [],
    this.initialDistributorId,
  });

  @override
  State<BeatOrderScreen> createState() => _BeatOrderScreenState();
}

class _BeatOrderScreenState extends State<BeatOrderScreen> {
  final Map<int, int> _qty = {};
  final _notesCtrl = TextEditingController();
  final String _idempotencyKey = const Uuid().v4();
  int? _selectedDistributorId;
  String _search = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedDistributorId = widget.initialDistributorId ??
        (widget.distributors.isNotEmpty
            ? Formatters.toInt(widget.distributors.first['id'])
            : null);
  }

  double get _subtotal {
    double sum = 0;
    for (final p in widget.products) {
      final q = _qty[p['id'] as int] ?? 0;
      if (q > 0) sum += Formatters.toDouble(p['selling_price']) * q;
    }
    return sum;
  }

  double get _discount {
    double sum = 0;
    for (final p in widget.products) {
      final q = _qty[p['id'] as int] ?? 0;
      if (q > 0) {
        final line = Formatters.toDouble(p['selling_price']) * q;
        final discRate = Formatters.toDouble(p['discount_rate']);
        sum += line * (discRate / 100);
      }
    }
    return sum;
  }

  double get _tax {
    double sum = 0;
    for (final p in widget.products) {
      final q = _qty[p['id'] as int] ?? 0;
      if (q > 0) {
        final line = Formatters.toDouble(p['selling_price']) * q;
        final discRate = Formatters.toDouble(p['discount_rate']);
        final taxable = line - line * (discRate / 100);
        final taxRate = Formatters.toDouble(p['tax_rate']);
        sum += taxable * (taxRate / 100);
      }
    }
    return sum;
  }

  double get _grandTotal => _subtotal - _discount + _tax;

  int get _totalQty => _qty.values.fold(0, (sum, q) => sum + q);

  Future<void> _submitOrder() async {
    final items = _qty.entries
        .where((e) => e.value > 0)
        .map((e) => {'product_id': e.key, 'quantity': e.value})
        .toList();
    if (items.isEmpty || _totalQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select quantity >= 1 for at least one product.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      double? lat;
      double? lng;
      try {
        final pos = await LocationHelper.getCurrentLocation();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (_) {}

      final res = await context.read<SalesFlowService>().createBeatVisitOrder(
            widget.requestId,
            widget.retailer['id'] as int,
            items: items,
            idempotencyKey: _idempotencyKey,
            distributorId: _selectedDistributorId,
            notes: _notesCtrl.text,
            latitude: lat,
            longitude: lng,
          );
      final order = Map<String, dynamic>.from(res['order'] ?? {});
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: NexColors.success),
              SizedBox(width: 8),
              Text('Order Confirmed'),
            ],
          ),
          content: Text(
            'Order ${order['order_number'] ?? ''} placed for ${widget.retailer['customer_name']}.\nDistributor: ${order['distributor_name'] ?? '-'}\n\nTotal: ${Formatters.currency(order['grand_total'] != null ? Formatters.toDouble(order['grand_total']) : _grandTotal)}',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.products.where((p) {
      if (_search.trim().isEmpty) return true;
      return '${p['name']} ${p['sku']}'.toLowerCase().contains(_search.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text('Order • ${widget.retailer['customer_name']}')),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Subtotal'),
                Text(Formatters.currency(_subtotal)),
              ]),
              if (_discount > 0)
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Discount'),
                  Text('-${Formatters.currency(_discount)}', style: const TextStyle(color: NexColors.success)),
                ]),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Tax'),
                Text(Formatters.currency(_tax)),
              ]),
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Grand Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(Formatters.currency(_grandTotal), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: NexColors.primary)),
              ]),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _submitting || _totalQty <= 0 || _grandTotal <= 0 ? null : _submitOrder,
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: _submitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Submit Order'),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          if (widget.distributors.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: DropdownButtonFormField<int>(
                value: _selectedDistributorId,
                decoration: const InputDecoration(
                  labelText: 'Select Distributor (Wholesale) *',
                  prefixIcon: Icon(Icons.business_outlined),
                  isDense: true,
                ),
                items: widget.distributors
                    .map(
                      (d) => DropdownMenuItem<int>(
                        value: Formatters.toInt(d['id']),
                        child: Text(
                          '${d['name']}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedDistributorId = v),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search products...',
                isDense: true,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                ...filtered.map((p) {
                  final id = p['id'] as int;
                  final stock = Formatters.toInt(p['current_stock']);
                  final q = _qty[id] ?? 0;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(
                                  '${Formatters.currency(Formatters.toDouble(p['selling_price']))} • Stock: $stock',
                                  style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: q > 0 ? () => setState(() => _qty[id] = q - 1) : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('$q', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          IconButton(
                            onPressed: q < stock ? () => setState(() => _qty[id] = q + 1) : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(labelText: 'Order Notes (optional)'),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
