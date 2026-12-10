import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';

class DetectedLocation {
  const DetectedLocation({
    required this.latitude,
    required this.longitude,
    this.state = '',
    this.district = '',
    this.taluka = '',
    this.village = '',
  });

  final double latitude;
  final double longitude;
  final String state;
  final String district;
  final String taluka;
  final String village;
}

class LocationHelper {
  /// Requests location permission if needed, fetches GPS coordinates,
  /// and reverse-geocodes address fields via OpenStreetMap Nominatim.
  static Future<DetectedLocation> detectCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Please turn on Location / GPS in phone settings.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception(
          'Location permission denied. You can enter your address manually.');
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    );

    String state = '';
    String district = '';
    String taluka = '';
    String village = '';

    try {
      final uri = Uri.parse(
        '${AppConfig.nominatimReverseBaseUrl}?lat=${pos.latitude}&lon=${pos.longitude}&format=json&addressdetails=1',
      );
      final resp = await http.get(uri, headers: {
        'User-Agent': 'Agrinex-Mobile/1.0'
      }).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final addr = (data['address'] as Map<String, dynamic>?) ?? const {};
        state = (addr['state'] ?? '').toString();
        district =
            (addr['state_district'] ?? addr['county'] ?? addr['city'] ?? '')
                .toString();
        taluka = (addr['suburb'] ??
                addr['town'] ??
                addr['municipality'] ??
                addr['county'] ??
                '')
            .toString();
        village = (addr['village'] ??
                addr['hamlet'] ??
                addr['town'] ??
                addr['city_district'] ??
                addr['road'] ??
                '')
            .toString();
      }
    } catch (_) {
      // Keep raw GPS coordinates even if reverse geocoding is offline.
    }

    return DetectedLocation(
      latitude: pos.latitude,
      longitude: pos.longitude,
      state: state,
      district: district,
      taluka: taluka,
      village: village,
    );
  }
}
