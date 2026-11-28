import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// GPS helper. Returns null (never throws) when location is off or denied.
class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  /// Last known position, shared by all screens (used for distances).
  Position? last;

  Future<Position?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return last;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return last;
      }
      last = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return last;
    } catch (e) {
      debugPrint('Location failed: $e');
      return last;
    }
  }

  /// Distance in metres from the last known position, or null if unknown.
  double? distanceTo(double? lat, double? lng) {
    final p = last;
    if (p == null || lat == null || lng == null) return null;
    return Geolocator.distanceBetween(p.latitude, p.longitude, lat, lng);
  }

  static String format(double meters) =>
      meters < 1000 ? '${meters.round()} m' : '${(meters / 1000).toStringAsFixed(1)} km';
}
