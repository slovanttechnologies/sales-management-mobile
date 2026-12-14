import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../models/retailer_model.dart';
import '../../services/beat_service.dart';
import '../../services/order_service.dart';
import '../../services/product_service.dart';
import '../../services/sync_service.dart';

class CreateOrderScreen extends StatefulWidget {
  final RetailerModel? initialRetailer;
  final int? initialBeatId;

  const CreateOrderScreen({
    super.key,
    this.initialRetailer,
    this.initialBeatId,
  });

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  List<RetailerModel> _retailers = [];
  List<ProductModel> _products = [];
  RetailerModel? _selectedRetailer;
  final Map<int, int> _cart = {};
  final _notesCtrl = TextEditingController();
  String _productSearch = '';
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedRetailer = widget.initialRetailer;
    _loadData();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final beatSvc = context.read<BeatService>();
      final prodSvc = context.read<ProductService>();
      final results = await Future.wait([
        beatSvc.getRetailers(),
        prodSvc.getProducts(limit: 50),
      ]);
      if (mounted) {
        setState(() {
          _retailers = results[0] as List<RetailerModel>;
          _products = results[1] as List<ProductModel>;
          if (_selectedRetailer == null && _retailers.isNotEmpty) {
            _selectedRetailer = _retailers.first;
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  double get _estimatedTotal {
    double total = 0;
    for (final entry in _cart.entries) {
      final product = _products.where((p) => p.id == entry.key).firstOrNull;
      if (product != null) {
        total += product.sellingPrice * entry.value;
      }
    }
    return total;
  }

  Future<void> _submitOrder() async {
    if (_selectedRetailer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a retailer')),
      );
      return;
    }
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one product to the order')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final items = _cart.entries
          .map((e) => {'product_id': e.key, 'quantity': e.value})
          .toList();

      await context.read<OrderService>().createOrder(
            customerId: _selectedRetailer!.id,
            beatId: widget.initialBeatId,
            items: items,
            notes: _notesCtrl.text,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order submitted successfully'),
            backgroundColor: NexColors.success,
          ),
        );
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      if (e.isNetworkError && mounted) {
        await context.read<SyncService>().queueOfflineOrder(
              customerId: _selectedRetailer!.id,
              beatId: widget.initialBeatId,
              items: _cart.entries
                  .map((e) => {'product_id': e.key, 'quantity': e.value})
                  .toList(),
              notes: _notesCtrl.text,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Offline: Order queued and will sync when back online.'),
              backgroundColor: NexColors.warning,
            ),
          );
          Navigator.pop(context, true);
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visibleProducts = _productSearch.trim().isEmpty
        ? _products
        : _products
            .where((p) =>
                p.name.toLowerCase().contains(_productSearch.toLowerCase()) ||
                p.sku.toLowerCase().contains(_productSearch.toLowerCase()))
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Create Sales Order')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: DropdownButtonFormField<int>(
                    value: _selectedRetailer?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Retailer *',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    items: _retailers
                        .map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              r.customerName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) {
                      setState(() {
                        _selectedRetailer =
                            _retailers.where((r) => r.id == id).firstOrNull;
                      });
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _productSearch = v),
                    decoration: const InputDecoration(
                      hintText: 'Filter products...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: visibleProducts.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final p = visibleProducts[i];
                      final qty = _cart[p.id] ?? 0;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${Formatters.currency(p.sellingPrice)} • Stock: ${p.currentStock}',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: qty > 0
                                        ? () {
                                            setState(() {
                                              if (qty <= 1) {
                                                _cart.remove(p.id);
                                              } else {
                                                _cart[p.id] = qty - 1;
                                              }
                                            });
                                          }
                                        : null,
                                    icon: const Icon(
                                        Icons.remove_circle_outline_rounded),
                                  ),
                                  SizedBox(
                                    width: 26,
                                    child: Text(
                                      '$qty',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: p.currentStock > qty
                                        ? () {
                                            setState(() {
                                              _cart[p.id] = qty + 1;
                                            });
                                          }
                                        : null,
                                    icon: const Icon(
                                        Icons.add_circle_outline_rounded),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      top: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: _notesCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Delivery notes (optional)',
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_cart.length} items (${_cart.values.fold(0, (a, b) => a + b)} units)',
                                  style: theme.textTheme.bodySmall,
                                ),
                                Text(
                                  Formatters.currency(_estimatedTotal),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              width: 170,
                              child: ElevatedButton(
                                onPressed: _submitting ? null : _submitOrder,
                                child: _submitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Submit Order'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
