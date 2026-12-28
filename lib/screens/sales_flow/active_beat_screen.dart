import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_helper.dart';
import '../../services/sales_flow_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/skeleton_loader.dart';
import 'retailer_store_visit_screen.dart';

class ActiveBeatScreen extends StatefulWidget {
  final int requestId;
  const ActiveBeatScreen({super.key, required this.requestId});

  @override
  State<ActiveBeatScreen> createState() => _ActiveBeatScreenState();
}

class _ActiveBeatScreenState extends State<ActiveBeatScreen> {
  final _filters = ['All', 'Not Visited', 'Order Placed', 'No Order', 'Store Closed', 'Visited'];
  String _statusFilter = 'All';
  String _sortBy = 'nearby';
  String _search = '';
  double? _lat;
  double? _lng;
  bool _gpsAvailable = false;

  Map<String, dynamic>? _beatVisit;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _retailers = [];
  bool _loading = true;
  bool _completing = false;
  String? _error;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    try {
      final pos = await LocationHelper.getCurrentLocation()
          .timeout(const Duration(milliseconds: 1200));
      _lat = pos.latitude;
      _lng = pos.longitude;
    } catch (_) {}
    if (mounted) {
      await _load();
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await context.read<SalesFlowService>().getBeatRetailers(
            widget.requestId,
            lat: _lat,
            lng: _lng,
            search: _search,
            statusFilter: _statusFilter,
            sortBy: _sortBy,
          );
      if (mounted) {
        setState(() {
          _beatVisit = Map<String, dynamic>.from(res['beatVisit'] ?? {});
          _summary = Map<String, dynamic>.from(res['summary'] ?? {});
          _gpsAvailable = res['gpsAvailable'] == true;
          _retailers = List<Map<String, dynamic>>.from(res['retailers'] ?? []);
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _visitColor(String st) {
    switch (st) {
      case 'Order Placed':
        return NexColors.success;
      case 'No Order':
        return NexColors.warning;
      case 'Store Closed':
        return NexColors.danger;
      case 'Visited':
        return NexColors.info;
      default:
        return NexColors.darkTextMuted;
    }
  }

  Future<void> _openNavigate(Map<String, dynamic> r) async {
    final lat = r['latitude'] != null ? Formatters.toDouble(r['latitude']) : null;
    final lng = r['longitude'] != null ? Formatters.toDouble(r['longitude']) : null;
    if (lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('GPS coordinates are not registered for this retailer.')),
      );
      return;
    }
    try {
      await context.read<SalesFlowService>().openMaps(lat, lng, '${r['customer_name']}');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open maps application.')),
        );
      }
    }
  }

  Future<void> _confirmEndBeatVisit() async {
    setState(() => _completing = true);
    Map<String, dynamic> sum = _summary;
    try {
      final res = await context.read<SalesFlowService>().getVisitSummary(widget.requestId);
      sum = Map<String, dynamic>.from(res['summary'] ?? _summary);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _completing = false);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End Beat Visit Summary'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sumRow('Total Retailers in Beat', '${sum['totalRetailers'] ?? 0}'),
            _sumRow('Retailers Visited', '${sum['retailersVisited'] ?? 0}'),
            _sumRow('Orders Placed', '${sum['ordersPlaced'] ?? 0}'),
            _sumRow('No Order Visits', '${sum['noOrderVisits'] ?? 0}'),
            _sumRow('Closed Stores', '${sum['closedStores'] ?? 0}'),
            const Divider(height: 18),
            _sumRow(
              'Total Order Value',
              Formatters.currency(Formatters.toDouble(sum['totalOrderValue'])),
              bold: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep Visiting')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NexColors.success),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Complete Visit'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    setState(() => _completing = true);
    try {
      double? lat = _lat;
      double? lng = _lng;
      try {
        final pos = await LocationHelper.getCurrentLocation();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (_) {}
      await context.read<SalesFlowService>().completeBeatVisit(
            widget.requestId,
            latitude: lat,
            longitude: lng,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Beat visit completed successfully!')),
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  Widget _sumRow(String label, String val, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.normal)),
            Text(val, style: TextStyle(fontWeight: FontWeight.w700, color: bold ? NexColors.success : null)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final visited = Formatters.toInt(_summary['retailersVisited']);
    final total = Formatters.toInt(_summary['totalRetailers']);
    final progress = total > 0 ? visited / total : 0.0;
    final isCompleted = _beatVisit?['status'] == 'Completed';

    return Scaffold(
      appBar: AppBar(
        title: Text('${_beatVisit?['beat_name'] ?? 'Active Beat'}'),
        actions: [
          IconButton(
            tooltip: _sortBy == 'nearby' ? 'Sorted by Nearest' : 'Sorted by Name',
            icon: Icon(_sortBy == 'nearby' ? Icons.near_me : Icons.sort_by_alpha),
            onPressed: () {
              setState(() => _sortBy = _sortBy == 'nearby' ? 'name' : 'nearby');
              _load();
            },
          ),
        ],
      ),
      bottomNavigationBar: isCompleted
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ElevatedButton.icon(
                  onPressed: _completing ? null : _confirmEndBeatVisit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NexColors.success,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(_completing ? 'Loading Summary...' : 'End Beat Visit ($visited/$total)'),
                ),
              ),
            ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${_beatVisit?['distributor_name'] ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          _gpsAvailable ? Icons.gps_fixed : Icons.gps_off,
                          size: 14,
                          color: _gpsAvailable ? NexColors.success : NexColors.warning,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _gpsAvailable ? 'GPS Active • Nearby' : 'GPS Unavailable',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress, minHeight: 7, borderRadius: BorderRadius.circular(6)),
                const SizedBox(height: 6),
                Text(
                  '$visited of $total retailers visited • Orders: ${_summary['ordersPlaced'] ?? 0} (${Formatters.currency(Formatters.toDouble(_summary['totalOrderValue']))})',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search retailers in this beat...',
                isDense: true,
              ),
              onChanged: (v) {
                _search = v;
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 300), () {
                  if (mounted) _load(silent: true);
                });
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final f = _filters[i];
                return ChoiceChip(
                  label: Text(f),
                  selected: _statusFilter == f,
                  onSelected: (_) {
                    setState(() => _statusFilter = f);
                    _load();
                  },
                );
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const SkeletonList()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _load)
                    : _retailers.isEmpty
                        ? const EmptyState(
                            icon: Icons.storefront_outlined,
                            title: 'No retailers found',
                            message: 'No matching retailers inside this beat.',
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                              itemCount: _retailers.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final r = _retailers[i];
                                final st = (r['visit_status'] ?? 'Not Visited').toString();
                                final color = _visitColor(st);
                                final lastOrder = r['last_order'] as Map<String, dynamic>?;

                                return Card(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => RetailerStoreVisitScreen(
                                            requestId: widget.requestId,
                                            retailerId: r['id'] as int,
                                            distanceLabel: '${r['distance_label']}',
                                          ),
                                        ),
                                      );
                                      _load();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  '${r['customer_name']}',
                                                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: NexColors.info.withValues(alpha: 0.14),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  '${r['distance_label']}',
                                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: NexColors.info),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${r['customer_code']} • ${r['phone'] ?? ''}',
                                            style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                          ),
                                          if ('${r['address'] ?? ''}'.isNotEmpty)
                                            Text(
                                              '${r['address']}',
                                              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                            ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: color.withValues(alpha: 0.14),
                                                  borderRadius: BorderRadius.circular(16),
                                                  border: Border.all(color: color.withValues(alpha: 0.35)),
                                                ),
                                                child: Text(
                                                  st,
                                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                                                ),
                                              ),
                                              const Spacer(),
                                              TextButton.icon(
                                                onPressed: () => _openNavigate(r),
                                                icon: const Icon(Icons.directions, size: 16),
                                                label: const Text('Navigate'),
                                              ),
                                            ],
                                          ),
                                          if (lastOrder != null)
                                            Text(
                                              'Last order: ${lastOrder['order_number']} (${Formatters.currency(Formatters.toDouble(lastOrder['grand_total']))})',
                                              style: const TextStyle(fontSize: 11.5, color: NexColors.success),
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
