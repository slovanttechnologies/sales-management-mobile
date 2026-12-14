import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/status_badge.dart';
import '../sales_flow/beat_visit_requests_screen.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  final int refreshSignal;

  const OrdersScreen({super.key, this.refreshSignal = 0});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const _statuses = [
    'All',
    'Pending',
    'Approved',
    'Confirmed',
    'Invoiced',
    'Delivered',
    'Cancelled',
  ];

  List<OrderModel> _orders = [];
  String _selectedStatus = 'All';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  @override
  void didUpdateWidget(covariant OrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      _loadOrders();
    }
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await context.read<OrderService>().getOrders(
            status: _selectedStatus,
          );
      if (mounted) setState(() => _orders = list);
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
      appBar: AppBar(title: const Text('Sales Orders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Beat Visit Required'),
              content: const Text(
                'Direct order creation is disabled. Please request and get an approved Beat Visit, enter the beat, and check in at a retailer store to place an order.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const BeatVisitRequestsScreen(),
                      ),
                    );
                  },
                  child: const Text('Go to Beats'),
                ),
              ],
            ),
          );
        },
        icon: const Icon(Icons.lock_outline_rounded),
        label: const Text('Make Order'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final s = _statuses[i];
                return ChoiceChip(
                  label: Text(s),
                  selected: _selectedStatus == s,
                  onSelected: (_) {
                    setState(() => _selectedStatus = s);
                    _loadOrders();
                  },
                );
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const SkeletonList()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _loadOrders)
                    : RefreshIndicator(
                        onRefresh: _loadOrders,
                        child: _orders.isEmpty
                            ? ListView(
                                children: [
                                  EmptyState(
                                    icon: Icons.receipt_long_outlined,
                                    title: 'No orders found',
                                    message:
                                        'Request an approved Beat Visit and check in at a retailer store to place an order.',
                                    actionLabel: 'Go to Beat Visits',
                                    onAction: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const BeatVisitRequestsScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 6, 16, 84),
                                itemCount: _orders.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (ctx, i) {
                                  final order = _orders[i];
                                  return Card(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () async {
                                        final dash =
                                            context.read<DashboardProvider>();
                                        final updated =
                                            await Navigator.push<bool>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => OrderDetailScreen(
                                                orderId: order.id),
                                          ),
                                        );
                                        if (updated == true && mounted) {
                                          _loadOrders();
                                          dash.loadDashboard();
                                        }
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  order.orderNumber,
                                                  style: theme
                                                      .textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                StatusBadge(
                                                    label: order.status),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              order.customerName,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  Formatters.date(
                                                      order.orderDate),
                                                  style: theme
                                                      .textTheme.bodySmall
                                                      ?.copyWith(
                                                    color: theme
                                                        .colorScheme.onSurface
                                                        .withValues(alpha: 0.6),
                                                  ),
                                                ),
                                                Text(
                                                  Formatters.currency(
                                                      order.grandTotal),
                                                  style: theme
                                                      .textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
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
