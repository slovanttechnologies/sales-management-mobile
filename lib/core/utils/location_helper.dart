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

  static Future<GeoPoint> getCurrentLocation() async {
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
          timeLimit: Duration(seconds: 3),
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
