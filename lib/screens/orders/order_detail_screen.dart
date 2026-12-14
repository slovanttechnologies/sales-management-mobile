import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../widgets/error_view.dart';
import '../../widgets/status_badge.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderModel? _order;
  bool _isLoading = true;
  bool _cancelling = false;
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
      final order = await context.read<OrderService>().getOrderById(widget.orderId);
      if (mounted) setState(() => _order = order);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _cancelOrder() async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Cancellation Reason *',
            hintText: 'e.g. Retailer requested reschedule',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: NexColors.danger,
              minimumSize: const Size(110, 40),
            ),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await context
          .read<OrderService>()
          .cancelOrder(widget.orderId, reasonCtrl.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order cancelled and inventory restored'),
            backgroundColor: NexColors.success,
          ),
        );
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_order?.orderNumber ?? 'Order Details')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _order == null
                  ? const SizedBox.shrink()
                  : ListView(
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
                                      _order!.orderNumber,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    StatusBadge(label: _order!.status),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(_order!.customerName),
                                const SizedBox(height: 4),
                                Text(
                                  'Order Date: ${Formatters.date(_order!.orderDate)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                if (_order!.notes != null &&
                                    _order!.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Notes: ${_order!.notes}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Line Items (${_order!.items.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Column(
                            children: _order!.items.map((item) {
                              return ListTile(
                                title: Text(
                                  item.productName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  'Qty: ${item.quantity} × ${Formatters.currency(item.unitPrice)}',
                                ),
                                trailing: Text(
                                  Formatters.currency(item.totalAmount),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                _SummaryRow('Subtotal',
                                    Formatters.currency(_order!.subtotal)),
                                const SizedBox(height: 6),
                                _SummaryRow(
                                    'Tax', Formatters.currency(_order!.taxTotal)),
                                const SizedBox(height: 6),
                                _SummaryRow('Discount',
                                    '-${Formatters.currency(_order!.discountTotal)}'),
                                const Divider(height: 20),
                                _SummaryRow(
                                  'Grand Total',
                                  Formatters.currency(_order!.grandTotal),
                                  bold: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_order!.canCancel) ...[
                          const SizedBox(height: 20),
                          OutlinedButton.icon(
                            onPressed: _cancelling ? null : _cancelOrder,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: NexColors.danger,
                              side: const BorderSide(color: NexColors.danger),
                              minimumSize: const Size(double.infinity, 48),
                            ),
                            icon: const Icon(Icons.cancel_outlined),
                            label: Text(_cancelling
                                ? 'Cancelling...'
                                : 'Cancel Order'),
                          ),
                        ],
                      ],
                    ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _SummaryRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
