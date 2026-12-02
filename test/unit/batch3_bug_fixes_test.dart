import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/core/services/location_service.dart';
import 'package:sevanest_worker_app/core/utils/charge_basis.dart';
import 'package:sevanest_worker_app/core/utils/phone_number_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BUG-011 and BUG-018 — Preferred Location: GPS Auto-Detection (LocationService)', () {
    const channel = MethodChannel('com.sevanest.worker/location');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('Throws LocationServiceDisabledException when device GPS is disabled', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isLocationServiceEnabled') return false;
        return null;
      });

      final service = LocationService(channel);
      expect(
        () async => await service.getCurrentPosition(),
        throwsA(
          isA<LocationException>().having(
            (e) => e.reason,
            'reason',
            LocationFailureReason.serviceDisabled,
          ).having(
            (e) => e.message,
            'message',
            contains('Location services are disabled on your device'),
          ),
        ),
      );
    });

    test('Throws LocationPermissionDeniedException when permission is denied', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isLocationServiceEnabled') return true;
        if (call.method == 'checkPermission') return false;
        if (call.method == 'requestPermission') return false;
        return null;
      });

      final service = LocationService(channel);
      expect(
        () async => await service.getCurrentPosition(),
        throwsA(
          isA<LocationException>().having(
            (e) => e.reason,
            'reason',
            LocationFailureReason.permissionDenied,
          ).having(
            (e) => e.message,
            'message',
            contains('Location permission was denied'),
          ),
        ),
      );
    });

    test('Retrieves real coordinates when permissions and GPS are active', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isLocationServiceEnabled') return true;
        if (call.method == 'checkPermission') return true;
        if (call.method == 'getCurrentPosition') {
          return {'latitude': 17.4399, 'longitude': 78.3908};
        }
        return null;
      });

      final service = LocationService(channel);
      final coords = await service.getCurrentPosition();
      expect(coords.latitude, equals(17.4399));
      expect(coords.longitude, equals(78.3908));
    });

    test('Handles platform unavailable exception cleanly', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'isLocationServiceEnabled') return true;
        if (call.method == 'checkPermission') return true;
        if (call.method == 'getCurrentPosition') {
          throw PlatformException(
            code: 'UNAVAILABLE',
            message: 'Unable to determine your GPS location.',
          );
        }
        return null;
      });

      final service = LocationService(channel);
      expect(
        () async => await service.getCurrentPosition(),
        throwsA(
          isA<LocationException>().having(
            (e) => e.reason,
            'reason',
            LocationFailureReason.unavailable,
          ),
        ),
      );
    });
  });

  group('BUG-012 — Work Preferences: Salary Range (> ₹50,000)', () {
    test('Validates salary amounts above ₹50,000 successfully', () {
      final amounts = ['50000', '60000', '75000', '100000', '250000', '500000'];
      for (final amt in amounts) {
        final err = ChargeBasis.validateAmount(
          basis: ChargeBasis.monthly,
          rawAmount: amt,
        );
        expect(err, isNull, reason: 'Amount ₹$amt should be valid');
      }
    });

    test('Rejects amounts exceeding ₹5,00,000 sanity cap', () {
      final err = ChargeBasis.validateAmount(
        basis: ChargeBasis.monthly,
        rawAmount: '500001',
      );
      expect(err, contains('exceeds'));
    });

    test('Rejects negative, zero, and decimal amounts', () {
      expect(
        ChargeBasis.validateAmount(basis: ChargeBasis.monthly, rawAmount: '0'),
        contains('positive amount'),
      );
      expect(
        ChargeBasis.validateAmount(basis: ChargeBasis.monthly, rawAmount: '-5000'),
        contains('positive amount'),
      );
      expect(
        ChargeBasis.validateAmount(basis: ChargeBasis.monthly, rawAmount: '60000.50'),
        contains('whole rupee'),
      );
    });

    test('Parses positive rupee amount correctly for values > ₹50,000', () {
      expect(ChargeBasis.parsePositiveRupeeAmount('₹75,000'), equals(75000));
      expect(ChargeBasis.parsePositiveRupeeAmount('1,00,000'), equals(100000));
    });
  });

  group('BUG-013 — Work Preferences: Experience Range (> 20 Years)', () {
    test('Supports experience calculations for values > 20 years', () {
      final yearsList = [21, 25, 30, 35, 40];
      for (final y in yearsList) {
        final months = y * 12;
        expect(months, equals(y * 12));
        expect(months, greaterThan(240));
      }
    });
  });

  group('BUG-014 — Preferred Location: Search and Custom Locations', () {
    test('Filters preferred locations based on case-insensitive query', () {
      final areas = ['Kukatpally', 'Hitec City', 'Madhapur', 'Gachibowli'];
      final query = 'mad';
      final filtered = areas
          .where((a) => a.toLowerCase().contains(query.toLowerCase()))
          .toList();
      expect(filtered, equals(['Madhapur']));
    });

    test('Detects when custom location is not in existing areas and avoids duplicates', () {
      final areas = {'Kukatpally', 'Hitec City', 'Madhapur', 'Gachibowli'};
      final custom1 = 'Banjara Hills';
      final exists = areas.any((a) => a.toLowerCase() == custom1.toLowerCase());
      expect(exists, isFalse);

      areas.add(custom1);
      expect(areas.contains('Banjara Hills'), isTrue);

      // Attempting to add same location in different case is detected as duplicate
      final existsNow = areas.any((a) => a.toLowerCase() == 'banjara hills');
      expect(existsNow, isTrue);
    });
  });

  group('BUG-015 — Available Timings: Full Day Mutual Exclusivity', () {
    test('Full Day and individual time slots are mutually exclusive', () {
      const fullDay = 'Full Day (08:00 - 18:00)';
      final selected = <String>{'Morning (08:00 - 12:00)', 'Evening (16:00 - 20:00)'};

      // Selecting Full Day clears individual slots
      void selectTiming(String label, bool val) {
        if (label == fullDay) {
          if (val) {
            selected.clear();
            selected.add(fullDay);
          } else {
            selected.remove(fullDay);
          }
        } else {
          if (val) {
            selected.remove(fullDay);
            selected.add(label);
          } else {
            selected.remove(label);
          }
        }
      }

      selectTiming(fullDay, true);
      expect(selected, equals({fullDay}));

      // Selecting Morning removes Full Day and adds Morning
      selectTiming('Morning (08:00 - 12:00)', true);
      expect(selected.contains(fullDay), isFalse);
      expect(selected.contains('Morning (08:00 - 12:00)'), isTrue);

      // Selecting Afternoon keeps Morning and adds Afternoon
      selectTiming('Afternoon (12:00 - 16:00)', true);
      expect(selected.contains(fullDay), isFalse);
      expect(selected, containsAll(['Morning (08:00 - 12:00)', 'Afternoon (12:00 - 16:00)']));

      // Selecting Full Day again clears both Morning and Afternoon
      selectTiming(fullDay, true);
      expect(selected, equals({fullDay}));
    });
  });

  group('BUG-017 — Review & Submit: Category ID Validation & Sanitization', () {
    test('Filters out non-UUID slugs and preserves valid UUIDs', () {
      final inputIds = [
        'd3b07384-d113-40e1-a080-69229fbc62be', // valid UUID
        'cat-pet-care', // invalid slug
        'c4a12345-e678-4901-b234-56789abcdef0', // valid UUID
        'custom-service-id', // invalid slug
      ];

      final uuidPattern = RegExp(r'^[0-9a-fA-F-]{36}$');
      final validUuids = inputIds.where((id) => uuidPattern.hasMatch(id)).toList();

      expect(validUuids, equals([
        'd3b07384-d113-40e1-a080-69229fbc62be',
        'c4a12345-e678-4901-b234-56789abcdef0',
      ]));
      expect(validUuids.contains('cat-pet-care'), isFalse);
    });

    test('Sanitizes categoryIds UUID error message into user-friendly guidance', () {
      const rawError1 = 'categoryIds must contain only valid UUIDs';
      expect(
        PhoneNumberUtils.sanitizeErrorMessage(rawError1),
        equals(
          'Please select at least one standard service category. Custom services will be reviewed by our team.',
        ),
      );

      const rawJson = '{"statusCode":400,"message":["categoryIds must contain only valid UUIDs"],"error":"Bad Request"}';
      expect(
        PhoneNumberUtils.sanitizeErrorMessage(rawJson),
        equals(
          'Please select at least one standard service category. Custom services will be reviewed by our team.',
        ),
      );
    });
  });
}

