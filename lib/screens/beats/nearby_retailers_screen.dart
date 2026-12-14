import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/location_helper.dart';
import '../../models/retailer_model.dart';
import '../../services/insights_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/status_badge.dart';
import 'retailer_detail_screen.dart';

class NearbyRetailersScreen extends StatefulWidget {
  const NearbyRetailersScreen({super.key});

  @override
  State<NearbyRetailersScreen> createState() => _NearbyRetailersScreenState();
}

class _NearbyRetailersScreenState extends State<NearbyRetailersScreen> {
  List<RetailerModel> _retailers = [];
  GeoPoint? _currentPoint;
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
      final geo = await LocationHelper.getCurrentLocation();
      if (!mounted) return;
      final list = await context.read<InsightsService>().getNearbyRetailers(
            latitude: geo.latitude,
            longitude: geo.longitude,
          );
      if (mounted) {
        setState(() {
          _currentPoint = geo;
          _retailers = list;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nearby Retailers')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: Column(
                    children: [
                      if (_currentPoint != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          color: NexColors.primary.withValues(alpha: 0.1),
                          child: Row(
                            children: [
                              const Icon(Icons.my_location_rounded,
                                  size: 16, color: NexColors.primary),
                              const SizedBox(width: 8),
                              Text(
                                'GPS: ${_currentPoint!.latitude.toStringAsFixed(4)}, ${_currentPoint!.longitude.toStringAsFixed(4)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: NexColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: _retailers.isEmpty
                            ? const EmptyState(
                                icon: Icons.location_off_outlined,
                                title: 'No nearby retailers',
                                message:
                                    'No retailers with GPS coordinates were found nearby.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _retailers.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (ctx, i) {
                                  final r = _retailers[i];
                                  return Card(
                                    child: ListTile(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              RetailerDetailScreen(retailer: r),
                                        ),
                                      ),
                                      title: Text(
                                        r.customerName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                      subtitle: Text(
                                        '${r.customerCode} • ${r.address}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: StatusBadge(
                                        label: r.isVisitedToday
                                            ? 'Visited'
                                            : 'Pending',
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
