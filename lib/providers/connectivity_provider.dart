import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class ConnectivityProvider extends ChangeNotifier {
  bool _isOffline = false;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool get isOffline => _isOffline;

  Future<void> initialize() async {
    try {
      final results = await Connectivity().checkConnectivity();
      _isOffline = results.every((r) => r == ConnectivityResult.none);
      notifyListeners();

      _subscription = Connectivity().onConnectivityChanged.listen((results) {
        final offline = results.every((r) => r == ConnectivityResult.none);
        if (offline != _isOffline) {
          _isOffline = offline;
          notifyListeners();
        }
      });
    } catch (_) {
      _isOffline = false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
