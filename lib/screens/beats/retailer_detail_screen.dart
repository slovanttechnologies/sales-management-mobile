import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_helper.dart';
import '../../models/retailer_model.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/beat_service.dart';
import '../../services/insights_service.dart';
import '../../services/sync_service.dart';
import '../../widgets/status_badge.dart';
import '../orders/create_order_screen.dart';

class RetailerDetailScreen extends StatefulWidget {
  final RetailerModel retailer;
  final int? beatId;

  const RetailerDetailScreen({
    super.key,
    required this.retailer,
    this.beatId,
  });

  @override
  State<RetailerDetailScreen> createState() => _RetailerDetailScreenState();
}

class _RetailerDetailScreenState extends State<RetailerDetailScreen> {
  late bool _isVisitedToday;
  int? _activeVisitId;
  bool _visitLoading = false;

  @override
  void initState() {
    super.initState();
    _isVisitedToday = widget.retailer.isVisitedToday;
    _activeVisitId = widget.retailer.todayVisitId;
  }

  Future<void> _startVisit() async {
    setState(() => _visitLoading = true);
    try {
      final geo = await LocationHelper.getCurrentLocation();
      if (!mounted) return;
      final visit = await context.read<BeatService>().visitCheckIn(
            retailerId: widget.retailer.id,
            beatId: widget.beatId,
            latitude: geo.latitude,
            longitude: geo.longitude,
          );
      if (mounted) {
        setState(() {
          _isVisitedToday = true;
          _activeVisitId = visit.id;
        });
        context.read<DashboardProvider>().loadDashboard();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Visit checked in'),
            backgroundColor: NexColors.success,
          ),
        );
      }
    } on ApiException catch (e) {
      if (e.isNetworkError && mounted) {
        final geo = await LocationHelper.getCurrentLocation();
        if (!mounted) return;
        await context.read<SyncService>().queueOfflineVisit(
              retailerId: widget.retailer.id,
              beatId: widget.beatId,
              latitude: geo.latitude,
              longitude: geo.longitude,
            );
        if (mounted) {
          setState(() => _isVisitedToday = true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Offline: Visit queued for sync.'),
              backgroundColor: NexColors.warning,
            ),
          );
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _visitLoading = false);
    }
  }

  Future<void> _completeVisit() async {
    if (_activeVisitId == null) return;
    final summaryController = TextEditingController(
      text: 'Visited retailer, reviewed stock and discussed order.',
    );
    final collectionController = TextEditingController(text: '0');
    String? photoPath;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Complete Visit'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: summaryController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Visit Summary'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: collectionController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Payment Collected (₹)',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final file = await picker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 75,
                    );
                    if (file != null) {
                      setModalState(() => photoPath = file.path);
                    }
                  },
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text(
                    photoPath == null ? 'Attach Store Photo' : 'Photo Attached',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
              child: const Text('Complete'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _visitLoading = true);
    try {
      final geo = await LocationHelper.getCurrentLocation();
      if (!mounted) return;

      final photos = <String>[];
      if (photoPath != null) {
        final uploaded =
            await context.read<InsightsService>().uploadImage(photoPath!);
        if (uploaded.isNotEmpty) photos.add(uploaded);
      }

      if (!mounted) return;
      final collected =
          double.tryParse(collectionController.text.trim()) ?? 0.0;

      await context.read<BeatService>().visitCheckOut(
            visitId: _activeVisitId!,
            summary: summaryController.text.trim(),
            collectionAmount: collected,
            photos: photos,
            latitude: geo.latitude,
            longitude: geo.longitude,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Visit completed'),
            backgroundColor: NexColors.success,
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _visitLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.retailer;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(r.customerName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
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
                      Text(
                        r.customerCode,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: NexColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      StatusBadge(
                          label: _isVisitedToday ? 'Visited Today' : 'Pending'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    r.customerName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(icon: Icons.phone_outlined, text: r.phone),
                  if (r.email != null && r.email!.isNotEmpty)
                    _InfoRow(icon: Icons.email_outlined, text: r.email!),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    text: [r.address, r.city, r.state]
                        .where((e) => e != null && e.isNotEmpty)
                        .join(', '),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _FinanceMetric(
                      label: 'Credit Limit',
                      value: Formatters.currency(r.creditLimit),
                      color: NexColors.info,
                    ),
                  ),
                  Expanded(
                    child: _FinanceMetric(
                      label: 'Outstanding',
                      value: Formatters.currency(r.outstandingAmount),
                      color: NexColors.warning,
                    ),
                  ),
                  Expanded(
                    child: _FinanceMetric(
                      label: 'Available',
                      value: Formatters.currency(r.availableCredit),
                      color: NexColors.success,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _visitLoading
                ? null
                : (_activeVisitId != null ? _completeVisit : _startVisit),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  _activeVisitId != null ? NexColors.warning : NexColors.primary,
            ),
            icon: _visitLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(_activeVisitId != null
                    ? Icons.check_circle_outline_rounded
                    : Icons.pin_drop_rounded),
            label: Text(
              _activeVisitId != null ? 'Check Out Visit' : 'Check In Visit',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateOrderScreen(
                    initialRetailer: r,
                    initialBeatId: widget.beatId,
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            icon: const Icon(Icons.add_shopping_cart_rounded),
            label: const Text('Create Sales Order'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: NexColors.darkTextSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _FinanceMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _FinanceMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
