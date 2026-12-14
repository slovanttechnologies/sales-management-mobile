import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_helper.dart';
import '../../services/sales_flow_service.dart';
import '../../widgets/error_view.dart';
import 'beat_order_screen.dart';

class RetailerStoreVisitScreen extends StatefulWidget {
  final int requestId;
  final int retailerId;
  final String distanceLabel;

  const RetailerStoreVisitScreen({
    super.key,
    required this.requestId,
    required this.retailerId,
    required this.distanceLabel,
  });

  @override
  State<RetailerStoreVisitScreen> createState() => _RetailerStoreVisitScreenState();
}

class _RetailerStoreVisitScreenState extends State<RetailerStoreVisitScreen> {
  Map<String, dynamic>? _data;
  bool _checkedIn = false;
  bool _loading = true;
  bool _submitting = false;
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
      final res = await context
          .read<SalesFlowService>()
          .getRetailerVisitDetail(widget.requestId, widget.retailerId);
      if (mounted) {
        setState(() {
          _data = res;
          if (res['currentVisit'] != null) _checkedIn = true;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _recordOutcome(String outcome) async {
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Mark as $outcome'),
        content: TextField(
          controller: notesCtrl,
          decoration: InputDecoration(
            labelText: 'Notes (optional)',
            hintText: outcome == 'Store Closed'
                ? 'e.g. Shutter closed at visit time'
                : 'e.g. Stock already sufficient',
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      double? lat;
      double? lng;
      try {
        final pos = await LocationHelper.getCurrentLocation();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (_) {}
      await context.read<SalesFlowService>().recordStoreVisitOutcome(
            widget.requestId,
            widget.retailerId,
            outcome: outcome,
            notes: notesCtrl.text,
            latitude: lat,
            longitude: lng,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Visit recorded as $outcome')),
      );
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.location_off_outlined, color: NexColors.danger, size: 22),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Check-In Blocked', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            content: Text(e.message, style: const TextStyle(fontSize: 13.5, height: 1.4)),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: NexColors.danger),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final retailer = _data?['retailer'] as Map<String, dynamic>?;
    final currentVisit = _data?['currentVisit'] as Map<String, dynamic>?;
    final previousOrders = List<Map<String, dynamic>>.from(_data?['previousOrders'] ?? []);
    final products = List<Map<String, dynamic>>.from(_data?['products'] ?? []);
    final availableDistributors =
        List<Map<String, dynamic>>.from(_data?['availableDistributors'] ?? []);
    final defaultDistributorId = Formatters.toInt(_data?['beatVisit']?['distributor_id']);
    final visitStatus = currentVisit?['visit_outcome']?.toString() ?? 'Not Visited';
    final isCompleted = _data?['beatVisit']?['status'] == 'Completed';

    return Scaffold(
      appBar: AppBar(title: Text('${retailer?['customer_name'] ?? 'Store Visit'}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${retailer?['customer_code']}', style: const TextStyle(fontWeight: FontWeight.w700, color: NexColors.primary)),
                                Chip(label: Text(visitStatus)),
                              ],
                            ),
                            Text('${retailer?['customer_name']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text('Phone: ${retailer?['phone'] ?? '—'}'),
                            Text('Address: ${retailer?['address'] ?? '—'}'),
                            Text('Distance: ${widget.distanceLabel}'),
                            const SizedBox(height: 8),
                            Text(
                              'Credit Limit: ${Formatters.currency(Formatters.toDouble(retailer?['credit_limit']))}',
                              style: const TextStyle(fontWeight: FontWeight.w600, color: NexColors.success),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (!isCompleted) ...[
                      if (!_checkedIn && visitStatus == 'Not Visited') ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: NexColors.warning.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: NexColors.warning.withValues(alpha: 0.35)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: NexColors.warning, size: 18),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Check in at this store first to unlock order creation.',
                                  style: TextStyle(fontSize: 12.5, color: NexColors.warning),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _submitting
                              ? null
                              : () async {
                                  setState(() => _submitting = true);
                                  try {
                                    final pos = await LocationHelper.getCurrentLocation();
                                    await context.read<SalesFlowService>().recordStoreVisitOutcome(
                                          widget.requestId,
                                          widget.retailerId,
                                          outcome: 'Visited',
                                          notes: 'Checked in at store',
                                          latitude: pos.latitude,
                                          longitude: pos.longitude,
                                        );
                                    if (!mounted) return;
                                    setState(() => _checkedIn = true);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Checked in at store! You can now place an order.')),
                                    );
                                    _load();
                                  } on ApiException catch (e) {
                                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                                  } finally {
                                    if (mounted) setState(() => _submitting = false);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            backgroundColor: NexColors.info,
                          ),
                          icon: const Icon(Icons.login_rounded),
                          label: Text(_submitting ? 'Checking In...' : 'Check In Store'),
                        ),
                        const SizedBox(height: 10),
                      ],
                      ElevatedButton.icon(
                        onPressed: _submitting || (!_checkedIn && visitStatus == 'Not Visited')
                            ? null
                            : () async {
                                final ordered = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BeatOrderScreen(
                                      requestId: widget.requestId,
                                      retailer: retailer!,
                                      products: products,
                                      distributors: availableDistributors,
                                      initialDistributorId: defaultDistributorId > 0 ? defaultDistributorId : null,
                                    ),
                                  ),
                                );
                                if (ordered == true) _load();
                              },
                        style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        icon: const Icon(Icons.shopping_cart_checkout),
                        label: Text(
                          (!_checkedIn && visitStatus == 'Not Visited')
                              ? 'Place Order (Check In First)'
                              : 'Place Order for Distributor',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _submitting || visitStatus == 'Order Placed'
                                  ? null
                                  : () => _recordOutcome('No Order'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(46),
                                foregroundColor: NexColors.warning,
                              ),
                              icon: const Icon(Icons.remove_shopping_cart_outlined, size: 18),
                              label: const Text('No Order'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _submitting || visitStatus == 'Order Placed'
                                  ? null
                                  : () => _recordOutcome('Store Closed'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(46),
                                foregroundColor: NexColors.danger,
                              ),
                              icon: const Icon(Icons.store_mall_directory_outlined, size: 18),
                              label: const Text('Store Closed'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],
                    const Text('Previous Orders', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (previousOrders.isEmpty)
                      const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('No previous orders for this retailer.')))
                    else
                      ...previousOrders.map((o) => Card(
                            child: ListTile(
                              title: Text('${o['order_number']}'),
                              subtitle: Text('${o['order_date']} • ${o['status']}'),
                              trailing: Text(
                                Formatters.currency(Formatters.toDouble(o['grand_total'])),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          )),
                    const SizedBox(height: 16),
                    Text('Available Products (${products.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    ...products.map((p) => Card(
                          child: ListTile(
                            title: Text('${p['name']}'),
                            subtitle: Text('Stock: ${p['current_stock']} ${p['unit'] ?? ''} • Tax: ${p['tax_rate'] ?? 0}%'),
                            trailing: Text(
                              Formatters.currency(Formatters.toDouble(p['selling_price'])),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        )),
                  ],
                ),
    );
  }
}
