import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/formatters.dart';
import '../../models/product_model.dart';
import '../../services/product_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/status_badge.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  List<CategoryModel> _categories = [];
  List<ProductModel> _products = [];
  int? _selectedCategoryId;
  String _search = '';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final service = context.read<ProductService>();
      final results = await Future.wait([
        service.getCategories(),
        service.getProducts(search: _search, categoryId: _selectedCategoryId),
      ]);
      if (mounted) {
        setState(() {
          _categories = results[0] as List<CategoryModel>;
          _products = results[1] as List<ProductModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadProducts() async {
    try {
      final list = await context.read<ProductService>().getProducts(
            search: _search,
            categoryId: _selectedCategoryId,
          );
      if (mounted) setState(() => _products = list);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Product Catalog')),
      body: _isLoading
          ? const SkeletonList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _loadInitial)
              : RefreshIndicator(
                  onRefresh: _loadInitial,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        child: TextField(
                          onChanged: (v) {
                            _search = v;
                            _loadProducts();
                          },
                          decoration: const InputDecoration(
                            hintText: 'Search products by name or SKU...',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        ),
                      ),
                      if (_categories.isNotEmpty)
                        SizedBox(
                          height: 50,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            scrollDirection: Axis.horizontal,
                            itemCount: _categories.length + 1,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (ctx, idx) {
                              if (idx == 0) {
                                return ChoiceChip(
                                  label: const Text('All'),
                                  selected: _selectedCategoryId == null,
                                  onSelected: (_) {
                                    setState(() => _selectedCategoryId = null);
                                    _loadProducts();
                                  },
                                );
                              }
                              final cat = _categories[idx - 1];
                              return ChoiceChip(
                                label: Text(cat.name),
                                selected: _selectedCategoryId == cat.id,
                                onSelected: (_) {
                                  setState(() => _selectedCategoryId = cat.id);
                                  _loadProducts();
                                },
                              );
                            },
                          ),
                        ),
                      Expanded(
                        child: _products.isEmpty
                            ? const EmptyState(
                                icon: Icons.inventory_2_outlined,
                                title: 'No products found',
                                message:
                                    'Try clearing filters or searching another SKU.',
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 6, 16, 20),
                                itemCount: _products.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (ctx, i) {
                                  final p = _products[i];
                                  return Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  p.name,
                                                  style: theme
                                                      .textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'SKU: ${p.sku}${p.categoryName != null ? ' • ${p.categoryName}' : ''}',
                                                  style: theme
                                                      .textTheme.bodySmall
                                                      ?.copyWith(
                                                    color: theme
                                                        .colorScheme.onSurface
                                                        .withValues(alpha: 0.6),
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                  children: [
                                                    Text(
                                                      Formatters.currency(
                                                          p.sellingPrice),
                                                      style: theme.textTheme
                                                          .titleSmall
                                                          ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      'Stock: ${p.currentStock} ${p.unit ?? 'pcs'}',
                                                      style: theme
                                                          .textTheme.bodySmall
                                                          ?.copyWith(
                                                        color: theme.colorScheme
                                                            .onSurface
                                                            .withValues(
                                                                alpha: 0.65),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          StatusBadge(
                                              label: p.stockStatusLabel),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
