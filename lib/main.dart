import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/main_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'services/attendance_service.dart';
import 'services/auth_service.dart';
import 'services/beat_service.dart';
import 'services/dashboard_service.dart';
import 'services/insights_service.dart';
import 'services/leave_service.dart';
import 'services/notification_service.dart';
import 'services/order_service.dart';
import 'services/product_service.dart';
import 'services/sales_flow_service.dart';
import 'services/storage_service.dart';
import 'services/sync_service.dart';
import 'services/travel_expense_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = StorageService();
  late final AuthProvider authProvider;

  final apiClient = ApiClient(
    storageService,
    onSessionExpired: () {
      authProvider.handleSessionExpired();
    },
  );

  final authService = AuthService(apiClient, storageService);
  authProvider = AuthProvider(authService, storageService);

  final themeProvider = ThemeProvider(storageService);
  final connectivityProvider = ConnectivityProvider();

  await Future.wait([
    themeProvider.initialize(),
    connectivityProvider.initialize(),
    authProvider.initialize(),
  ]);
  themeProvider.loadRemoteTheme(apiClient);

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: storageService),
        Provider.value(value: apiClient),
        Provider.value(value: authService),
        Provider(create: (_) => AttendanceService(apiClient)),
        Provider(create: (_) => BeatService(apiClient)),
        Provider(create: (_) => ProductService(apiClient)),
        Provider(create: (_) => OrderService(apiClient)),
        Provider(create: (_) => LeaveService(apiClient)),
        Provider(create: (_) => NotificationService(apiClient)),
        Provider(create: (_) => InsightsService(apiClient)),
        Provider(create: (_) => SalesFlowService(apiClient, storageService)),
        Provider(create: (_) => TravelExpenseService(apiClient, storageService)),
        Provider(create: (_) => SyncService(apiClient, storageService)),
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: connectivityProvider),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(DashboardService(apiClient)),
        ),
      ],
      child: const NexSalesApp(),
    ),
  );
}

class NexSalesApp extends StatefulWidget {
  const NexSalesApp({super.key});

  @override
  State<NexSalesApp> createState() => _NexSalesAppState();
}

class _NexSalesAppState extends State<NexSalesApp> {
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final auth = context.watch<AuthProvider>();

    Widget home;
    if (!_splashDone || auth.isInitializing) {
      home = SplashScreen(
        onFinished: () {
          if (mounted) setState(() => _splashDone = true);
        },
      );
    } else if (auth.isAuthenticated) {
      home = const MainShell();
    } else {
      home = const LoginScreen();
    }

    return MaterialApp(
      title: 'NexSales Field',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(remote: themeProvider.remoteColors),
      darkTheme: AppTheme.darkTheme(remote: themeProvider.remoteColors),
      themeMode: themeProvider.themeMode,
      home: home,
    );
  }
}
