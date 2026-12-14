import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/beat_model.dart';
import '../../models/retailer_model.dart';
import '../../services/beat_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/status_badge.dart';
import 'add_retailer_screen.dart';
import 'retailer_detail_screen.dart';
import '../sales_flow/beat_visit_requests_screen.dart';

class BeatsScreen extends StatefulWidget {
  const BeatsScreen({super.key});

  @override
  State<BeatsScreen> createState() => _BeatsScreenState();
}

class _BeatsScreenState extends State<BeatsScreen> {
  List<BeatModel> _beats = [];
  BeatModel? _selectedBeat;
  List<RetailerModel> _retailers = [];
  String _search = '';
  bool _isLoading = true;
  bool _loadingRetailers = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBeats();
  }

  Future<void> _loadBeats() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final service = context.read<BeatService>();
      final beats = await service.getBeats();
      BeatModel? today;
      try {
        today = await service.getTodayBeat();
      } catch (_) {}

      final initialBeat = today != null && beats.any((b) => b.id == today!.id)
          ? beats.firstWhere((b) => b.id == today!.id)
          : (beats.isNotEmpty ? beats.first : null);

      if (mounted) {
        setState(() {
          _beats = beats;
          _selectedBeat = initialBeat;
        });
      }

      await _loadRetailersForSelection();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRetailersForSelection() async {
    setState(() => _loadingRetailers = true);
    try {
      final service = context.read<BeatService>();
      final list = _selectedBeat != null
          ? await service.getBeatRetailers(_selectedBeat!.id)
          : await service.getRetailers(search: _search);
      if (mounted) {
        setState(() => _retailers = list);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingRetailers = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _search.trim().isEmpty
        ? _retailers
        : _retailers.where((r) {
            final q = _search.toLowerCase();
            return r.customerName.toLowerCase().contains(q) ||
                r.customerCode.toLowerCase().contains(q) ||
                r.address.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Beats & Retailers'),
        actions: [
          IconButton(
            tooltip: 'Beat Visit Requests',
            icon: const Icon(Icons.assignment_turned_in_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BeatVisitRequestsScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Register Retailer',
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: () async {
              final created = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      AddRetailerScreen(initialBeatId: _selectedBeat?.id),
                ),
              );
              if (created == true && mounted) {
                _loadRetailersForSelection();
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const SkeletonList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _loadBeats)
              : RefreshIndicator(
                  onRefresh: _loadBeats,
                  child: Column(
                    children: [
                      if (_beats.isNotEmpty)
                        SizedBox(
                          height: 54,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            scrollDirection: Axis.horizontal,
                            itemCount: _beats.length + 1,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (ctx, idx) {
                              if (idx == 0) {
                                final selected = _selectedBeat == null;
                                return ChoiceChip(
                                  label: const Text('All Retailers'),
                                  selected: selected,
                                  onSelected: (_) {
                                    setState(() => _selectedBeat = null);
                                    _loadRetailersForSelection();
                                  },
                                );
                              }
                              final beat = _beats[idx - 1];
                              final selected = _selectedBeat?.id == beat.id;
                              return ChoiceChip(
                                label: Text(beat.name),
                                selected: selected,
                                onSelected: (_) {
                                  setState(() => _selectedBeat = beat);
                                  _loadRetailersForSelection();
                                },
                              );
                            },
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                        child: TextField(
                          onChanged: (v) => setState(() => _search = v),
                          decoration: const InputDecoration(
                            hintText: 'Search retailers by name, code, address...',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _loadingRetailers
                            ? const Center(child: CircularProgressIndicator())
                            : filtered.isEmpty
                                ? EmptyState(
                                    icon: Icons.storefront_outlined,
                                    title: 'No retailers found',
                                    message: _search.isNotEmpty
                                        ? 'Try adjusting your search query.'
                                        : 'No retailers are assigned to this beat yet.',
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                        16, 0, 16, 20),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (ctx, i) {
                                      final r = filtered[i];
                                      return Card(
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          onTap: () async {
                                            await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    RetailerDetailScreen(
                                                  retailer: r,
                                                  beatId: _selectedBeat?.id,
                                                ),
                                              ),
                                            );
                                            if (mounted) {
                                              _loadRetailersForSelection();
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
                                                    Expanded(
                                                      child: Text(
                                                        r.customerName,
                                                        style: theme.textTheme
                                                            .titleSmall
                                                            ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                    StatusBadge(
                                                      label: r.isVisitedToday
                                                          ? 'Visited'
                                                          : 'Pending',
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${r.customerCode} • ${r.phone}',
                                                  style: theme
                                                      .textTheme.bodySmall
                                                      ?.copyWith(
                                                    color: theme
                                                        .colorScheme.onSurface
                                                        .withValues(alpha: 0.65),
                                                  ),
                                                ),
                                                if (r.address.isNotEmpty) ...[
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    r.address,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: theme.colorScheme
                                                          .onSurface
                                                          .withValues(
                                                              alpha: 0.55),
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 8),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(
                                                      'Credit Avail: ${Formatters.compactCurrency(r.availableCredit)}',
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color:
                                                            NexColors.success,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    Text(
                                                      'Due: ${Formatters.compactCurrency(r.outstandingAmount)}',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: r.outstandingAmount >
                                                                0
                                                            ? NexColors.warning
                                                            : theme.colorScheme
                                                                .onSurface
                                                                .withValues(
                                                                    alpha: 0.6),
                                                        fontWeight:
                                                            FontWeight.w600,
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
                    ],
                  ),
                ),
    );
  }
}
