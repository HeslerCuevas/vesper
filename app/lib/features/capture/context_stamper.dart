import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:vesper_core/vesper_core.dart';

import '../../app/providers.dart';

/// An approximate position. Rounded before it leaves the device, and never stored on a
/// card (Requirement 4.4).
class ApproxPosition {
  const ApproxPosition(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  /// About 1 km: enough for a neighborhood and its weather, not for a street.
  ApproxPosition rounded() => ApproxPosition(_round2(latitude), _round2(longitude));

  static double _round2(double v) => (v * 100).roundToDouble() / 100;
}

/// Where the user is, behind an interface so tests need no GPS.
abstract class PositionProvider {
  /// The current approximate position, or null when permission is off, the service is
  /// unavailable or [timeout] passes. Never throws.
  Future<ApproxPosition?> current({required Duration timeout});
}

/// `geolocator`, low accuracy, and silent about every failure: permission prompts must
/// never block a capture (GR-02).
class GeolocatorPositionProvider implements PositionProvider {
  const GeolocatorPositionProvider();

  @override
  Future<ApproxPosition?> current({required Duration timeout}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.low, timeLimit: timeout),
      );
      return ApproxPosition(p.latitude, p.longitude).rounded();
    } on Object {
      return null;
    }
  }
}

/// What `POST /v1/context` returns.
class ContextLookup {
  const ContextLookup({this.locationName, this.weatherCondition, this.tempC, this.timezone});

  final String? locationName;
  final WeatherCondition? weatherCondition;
  final double? tempC;
  final String? timezone;

  bool get isEmpty => locationName == null && weatherCondition == null && tempC == null;
}

/// The backend's context lookup (Open-Meteo plus a reverse geocode).
abstract class ContextApi {
  Future<ContextLookup?> lookup(ApproxPosition position);
}

/// Talks to `POST {baseUrl}/v1/context`. With no base URL (the backend is not deployed
/// or the build has no API URL) it returns null and the card keeps its time-only stamp.
class HttpContextApi implements ContextApi {
  HttpContextApi({required this.baseUrl, http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  @override
  Future<ContextLookup?> lookup(ApproxPosition position) async {
    if (baseUrl.isEmpty) return null;
    final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/v1/context');
    final response = await _client.post(
      uri,
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'lat': position.latitude, 'lon': position.longitude}),
    );
    if (response.statusCode != 200) return null;
    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) return null;
    final weather = WeatherCondition.values.where((w) => _wire(w) == json['weatherCondition']);
    final temp = json['tempC'];
    return ContextLookup(
      locationName: json['locationName'] as String?,
      weatherCondition: weather.firstOrNull,
      tempC: temp is num ? temp.toDouble() : null,
      timezone: json['timezone'] as String?,
    );
  }

  /// `partlyCloudy` travels as `partly_cloudy` (contracts use snake case).
  static String _wire(WeatherCondition w) =>
      w.name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
}

/// Adds place and weather to a card after it is saved (spec 02 task 7.1). The card
/// already exists with its time-only stamp; this only ever adds to it, and every
/// failure leaves it as it was, with no error shown.
class ContextStamper {
  ContextStamper({
    required this.position,
    required this.api,
    required this.patch,
    this.timeout = const Duration(seconds: 8),
  });

  final PositionProvider position;
  final ContextApi api;

  /// Writes the looked-up fields onto the card.
  final Future<void> Function(String cardId, ContextLookup lookup) patch;

  /// Position plus lookup must finish inside this (Requirement 4.3).
  final Duration timeout;

  /// Returns true when the card gained a place or weather.
  Future<bool> stamp(String cardId) async {
    final deadline = clock.now().add(timeout);
    try {
      return await _stamp(cardId, deadline).timeout(timeout, onTimeout: () => false);
    } on Object {
      return false;
    }
  }

  Future<bool> _stamp(String cardId, DateTime deadline) async {
    final here = await position.current(timeout: timeout);
    if (here == null) return false;
    final left = deadline.difference(clock.now());
    if (left <= Duration.zero) return false;
    final lookup = await api.lookup(here.rounded()).timeout(left);
    if (lookup == null || lookup.isEmpty) return false;
    await patch(cardId, lookup);
    return true;
  }
}

/// The app-wide API address, from `--dart-define=VESPER_API_URL=https://...`. Empty
/// means "no backend": captures digest locally and the stamp stays time-only.
final apiBaseUrlProvider = Provider<String>(
  (ref) => const String.fromEnvironment('VESPER_API_URL'),
);

final positionProviderProvider = Provider<PositionProvider>(
  (ref) => const GeolocatorPositionProvider(),
);

final contextApiProvider = Provider<ContextApi>(
  (ref) => HttpContextApi(baseUrl: ref.watch(apiBaseUrlProvider)),
);

final contextStamperProvider = Provider<ContextStamper>(
  (ref) => ContextStamper(
    position: ref.watch(positionProviderProvider),
    api: ref.watch(contextApiProvider),
    patch: (cardId, lookup) => ref
        .read(cardRepositoryProvider)
        .patchContextStamp(
          cardId,
          locationName: lookup.locationName,
          weatherCondition: lookup.weatherCondition,
          tempC: lookup.tempC,
          timezone: lookup.timezone,
        ),
  ),
);
