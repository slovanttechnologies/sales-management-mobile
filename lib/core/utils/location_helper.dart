import 'package:geolocator/geolocator.dart';

class GeoPoint {
  final double latitude;
  final double longitude;
  final double? accuracy;
  final bool isFallback;

  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.isFallback = false,
  });
}

class LocationHelper {
  /// Default coordinates (Bangalore MG Road) if emulator GPS is unavailable
  static const GeoPoint defaultEmulatorPoint = GeoPoint(
    latitude: 12.9716,
    longitude: 77.5946,
    accuracy: 10.0,
    isFallback: true,
  );

  static GeoPoint? _cachedPoint;
  static DateTime? _cachedAt;

  static Future<GeoPoint> getCurrentLocation({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _cachedPoint != null &&
        _cachedAt != null &&
        DateTime.now().difference(_cachedAt!).inSeconds < 30) {
      return _cachedPoint!;
    }

    try {
      final point = await _fetchWithTimeout().timeout(
        const Duration(milliseconds: 2500),
        onTimeout: () => _cachedPoint ?? defaultEmulatorPoint,
      );
      _cachedPoint = point;
      _cachedAt = DateTime.now();
      return point;
    } catch (_) {
      return _cachedPoint ?? defaultEmulatorPoint;
    }
  }

  static Future<GeoPoint> _fetchWithTimeout() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return defaultEmulatorPoint;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return defaultEmulatorPoint;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return defaultEmulatorPoint;
      }

      // Fast path: return last known position immediately if available
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return GeoPoint(
          latitude: lastKnown.latitude,
          longitude: lastKnown.longitude,
          accuracy: lastKnown.accuracy,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 2),
        ),
      );

      return GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
      );
    } catch (_) {
      return defaultEmulatorPoint;
    }
  }
}
