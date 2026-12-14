import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/location_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../services/attendance_service.dart';
import '../../widgets/error_view.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/status_badge.dart';
import '../attendance/attendance_screen.dart';
import '../beats/nearby_retailers_screen.dart';
import '../expenses/expenses_screen.dart';
import '../leaves/leaves_screen.dart';
import '../sales_flow/beat_visit_requests_screen.dart';
import '../notifications/notifications_screen.dart';
import '../targets/targets_screen.dart';

class DashboardScreen extends StatefulWidget {
  final void Function(int tabIndex) onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _attendanceLoading = false;

  Future<void> _handleAttendanceToggle(bool isCheckedIn) async {
    setState(() => _attendanceLoading = true);
    try {
      final geo = await LocationHelper.getCurrentLocation();
      if (!mounted) return;
      final attService = context.read<AttendanceService>();

      if (!isCheckedIn) {
        await attService.checkIn(
          latitude: geo.latitude,
          longitude: geo.longitude,
          address: geo.isFallback ? 'Field Location (GPS)' : 'Current GPS Location',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Checked in successfully'),
              backgroundColor: NexColors.success,
            ),
          );
        }
      } else {
        await attService.checkOut(
          latitude: geo.latitude,
          longitude: geo.longitude,
          address: geo.isFallback ? 'Field Location (GPS)' : 'Current GPS Location',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Checked out successfully'),
              backgroundColor: NexColors.success,
            ),
          );
        }
      }
      if (mounted) {
        await context.read<DashboardProvider>().loadDashboard();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: NexColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _attendanceLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final dash = context.watch<DashboardProvider>();
    final data = dash.data;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('NexSales'),
            Text(
              auth.employee?.fullName ?? auth.user?.name ?? 'Field Executive',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ).then((_) {
                    if (context.mounted) {
                      context.read<DashboardProvider>().loadDashboard();
                    }
                  });
                },
              ),
              if ((data?.unreadNotificationsCount ?? 0) > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: NexColors.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${data!.unreadNotificationsCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (dash.isLoading && data == null) {
            return const SkeletonDashboard();
          }
          if (dash.error != null && data == null) {
            return ErrorView(
              message: dash.error!,
              onRetry: () => dash.loadDashboard(),
            );
          }
          if (data == null) {
            return const SkeletonDashboard();
          }

          final visitProgress = data.totalAssignedRetailers > 0
              ? (data.retailersVisitedToday / data.totalAssignedRetailers)
                  .clamp(0.0, 1.0)
              : 0.0;

          return RefreshIndicator(
            onRefresh: () => dash.loadDashboard(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Attendance Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time_filled_rounded,
                                  size: 20,
                                  color: data.isCheckedIn
                                      ? NexColors.success
                                      : NexColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Daily Attendance',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            StatusBadge(
                              label: data.isCheckedOut
                                  ? 'Checked Out'
                                  : (data.isCheckedIn
                                      ? 'Checked In'
                                      : 'Not Checked In'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (data.checkInTime != null)
                          Text(
                            'In: ${Formatters.time(data.checkInTime)}'
                            '${data.checkOutTime != null ? '  •  Out: ${Formatters.time(data.checkOutTime)}' : ''}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.7),
                            ),
                          )
                        else
                          Text(
                            'Mark your attendance with GPS to begin field visits.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            if (!data.isCheckedOut)
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _attendanceLoading
                                      ? null
                                      : () => _handleAttendanceToggle(
                                          data.isCheckedIn),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: data.isCheckedIn
                                        ? NexColors.warning
                                        : NexColors.primary,
                                    minimumSize: const Size(0, 44),
                                  ),
                                  icon: _attendanceLoading
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Icon(
                                          data.isCheckedIn
                                              ? Icons.logout_rounded
                                              : Icons.login_rounded,
                                          size: 18,
                                        ),
                                  label: Text(
                                    data.isCheckedIn ? 'Check Out' : 'Check In',
                                  ),
                                ),
                              ),
                            if (!data.isCheckedOut) const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AttendanceScreen(),
                                  ),
                                ).then((_) {
                                  if (context.mounted) dash.loadDashboard();
                                });
                              },
                              child: const Text('History'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Today's Beat Card
                Card(
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BeatVisitRequestsScreen(),
                        ),
                      ).then((_) {
                        if (context.mounted) dash.loadDashboard();
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Today's Beat",
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      data.todayBeatName ?? 'All Assigned Beats',
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: visitProgress,
                              minHeight: 7,
                              backgroundColor: theme.colorScheme.primary
                                  .withValues(alpha: 0.14),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${data.retailersVisitedToday} of ${data.totalAssignedRetailers} retailers visited today • ${data.pendingVisits} pending',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // KPI Grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.42,
                  children: [
                    KpiCard(
                      title: "Today's Sales",
                      value: Formatters.compactCurrency(data.todaySalesAmount),
                      subtitle: '${data.todayOrdersCount} orders placed',
                      icon: Icons.currency_rupee_rounded,
                      accentColor: NexColors.success,
                      onTap: () => widget.onNavigateTab(3),
                    ),
                    KpiCard(
                      title: 'Monthly Sales',
                      value:
                          Formatters.compactCurrency(data.monthlyTotalSales),
                      subtitle: '${data.monthlyTotalOrders} total orders',
                      icon: Icons.bar_chart_rounded,
                      accentColor: NexColors.primary,
                      onTap: () => widget.onNavigateTab(3),
                    ),
                    KpiCard(
                      title: 'Avg Order Value',
                      value:
                          Formatters.compactCurrency(data.averageOrderValue),
                      subtitle: '${data.pendingOrders} pending today',
                      icon: Icons.analytics_outlined,
                      accentColor: NexColors.info,
                      onTap: () => widget.onNavigateTab(3),
                    ),
                    KpiCard(
                      title: 'Active Catalog',
                      value: '${data.activeProducts}',
                      subtitle: 'SKUs available',
                      icon: Icons.inventory_2_outlined,
                      accentColor: NexColors.warning,
                      onTap: () => widget.onNavigateTab(2),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Quick Actions
                Text(
                  'Quick Actions',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.route_rounded,
                        label: 'Beat Visits',
                        color: NexColors.primary,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.storefront_rounded,
                        label: 'Retailers',
                        color: NexColors.success,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.event_note_rounded,
                        label: 'Leaves',
                        color: NexColors.warning,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LeavesScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.track_changes_rounded,
                        label: 'Targets',
                        color: NexColors.info,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TargetsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Expenses',
                        color: NexColors.primary,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ExpensesScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionButton(
                        icon: Icons.near_me_outlined,
                        label: 'Nearby',
                        color: NexColors.success,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NearbyRetailersScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
