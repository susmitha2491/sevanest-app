import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Geographical coordinates model.
class LocationCoordinates {
  final double latitude;
  final double longitude;

  const LocationCoordinates({
    required this.latitude,
    required this.longitude,
  });

  @override
  String toString() => '($latitude, $longitude)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationCoordinates &&
          runtimeType == other.runtimeType &&
          latitude == other.latitude &&
          longitude == other.longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

/// Reasons for location detection failure.
enum LocationFailureReason {
  permissionDenied,
  permissionPermanentlyDenied,
  serviceDisabled,
  timeout,
  unavailable,
  notSupported,
}

/// Typed exception for location-related errors with user-friendly descriptions.
class LocationException implements Exception {
  final LocationFailureReason reason;
  final String message;

  const LocationException(this.reason, this.message);

  @override
  String toString() => message;
}

/// Service providing device location checks, permissions, and coordinate retrieval
/// through native platform channels without third-party dependencies.
class LocationService {
  static const MethodChannel _defaultChannel =
      MethodChannel('com.sevanest.worker/location');

  final MethodChannel _channel;

  LocationService([MethodChannel? channel])
      : _channel = channel ?? _defaultChannel;

  /// Checks whether GPS or network location services are enabled on the device.
  Future<bool> isLocationServiceEnabled() async {
    try {
      final bool? enabled =
          await _channel.invokeMethod<bool>('isLocationServiceEnabled');
      return enabled ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      if (e.code == 'SERVICE_DISABLED') return false;
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether location permission has been granted.
  Future<bool> checkPermission() async {
    try {
      final bool? granted =
          await _channel.invokeMethod<bool>('checkPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Requests location permission from the user.
  Future<bool> requestPermission() async {
    try {
      final bool? granted =
          await _channel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Retrieves the current device coordinates or throws a typed [LocationException].
  Future<LocationCoordinates> getCurrentPosition() async {
    // 1. Verify location hardware/service is enabled
    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        LocationFailureReason.serviceDisabled,
        'Location services are disabled on your device. Please enable GPS.',
      );
    }

    // 2. Verify or request location permissions
    var hasPermission = await checkPermission();
    if (!hasPermission) {
      hasPermission = await requestPermission();
      if (!hasPermission) {
        throw const LocationException(
          LocationFailureReason.permissionDenied,
          'Location permission was denied. Please allow location access in your device settings.',
        );
      }
    }

    // 3. Query native GPS coordinates
    try {
      final Map<dynamic, dynamic>? result =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getCurrentPosition');
      if (result == null ||
          result['latitude'] == null ||
          result['longitude'] == null) {
        throw const LocationException(
          LocationFailureReason.unavailable,
          'Unable to determine your GPS location. Please select your preferred areas manually.',
        );
      }
      return LocationCoordinates(
        latitude: (result['latitude'] as num).toDouble(),
        longitude: (result['longitude'] as num).toDouble(),
      );
    } on PlatformException catch (e) {
      if (e.code == 'PERMISSION_DENIED') {
        throw const LocationException(
          LocationFailureReason.permissionDenied,
          'Location permission was denied. Please allow location access in your device settings.',
        );
      } else if (e.code == 'SERVICE_DISABLED') {
        throw const LocationException(
          LocationFailureReason.serviceDisabled,
          'Location services are disabled on your device. Please enable GPS.',
        );
      }
      throw LocationException(
        LocationFailureReason.unavailable,
        e.message ??
            'Unable to determine your GPS location. Please select your preferred areas manually.',
      );
    } on MissingPluginException {
      throw const LocationException(
        LocationFailureReason.notSupported,
        'GPS auto-detection is not available on this platform. Please select your preferred areas manually.',
      );
    }
  }
}

/// Riverpod provider for [LocationService].
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

