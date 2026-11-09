import 'package:flutter_test/flutter_test.dart';
import 'package:sevanest_worker_app/features/auth/data/models/auth_session.dart';
import 'package:sevanest_worker_app/features/onboarding/data/models/worker_profile_model.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';

void main() {
  group('AuthSession Model', () {
    test('serializes and deserializes correctly', () {
      final json = {
        'accessToken': 'test_access_token',
        'refreshToken': 'test_refresh_token',
        'workerId': 'worker_123',
      };
      final session = AuthSession.fromJson(json, mobile: '9876543210');
      expect(session.accessToken, 'test_access_token');
      expect(session.refreshToken, 'test_refresh_token');
      expect(session.workerId, 'worker_123');
      expect(session.mobile, '9876543210');

      final serialized = session.toJson();
      expect(serialized['accessToken'], 'test_access_token');
      expect(serialized['workerId'], 'worker_123');
    });
  });

  group('WorkerProfileModel & WorkerAddressModel', () {
    test('parses nested address and previous employer accurately', () {
      final json = {
        'id': 'w_456',
        'name': 'Ramesh Kumar',
        'mobile': '9876543210',
        'experienceMonths': 36,
        'languages': ['Hindi', 'English'],
        'address': {
          'line': '4-5-6, Gandhi Nagar',
          'area': 'Kukatpally',
          'city': 'Hyderabad',
          'pincode': '500072',
        },
        'emergencyContact': {'name': 'Sunita Kumar', 'mobile': '9876543211'},
        'previousEmployer': {'name': 'Anand Sharma', 'mobile': '9876543212'},
      };

      final profile = WorkerProfileModel.fromJson(json);
      expect(profile.name, 'Ramesh Kumar');
      expect(profile.experienceMonths, 36);
      expect(profile.languages.length, 2);
      expect(profile.address?.pincode, '500072');
      expect(profile.emergencyContact?.mobile, '9876543211');
      expect(profile.previousEmployer?.name, 'Anand Sharma');
    });
  });

  group('VerificationStatusModel', () {
    test('parses checks array and verification level correctly', () {
      final json = {
        'level': 'IN_PROGRESS',
        'requiredChecks': ['IDENTITY', 'ADDRESS'],
        'checks': [
          {
            'checkType': 'IDENTITY',
            'status': 'SUBMITTED',
            'required': true,
            'submittedAt': '2026-10-12T10:00:00Z',
            'reviewedAt': null,
            'remarks': null,
            'recheckAt': null,
            'documents': [
              {
                'id': 'doc_001',
                'status': 'UPLOADED',
                'contentType': 'image/jpeg',
                'sizeBytes': 250000,
                'submitted': true,
                'createdAt': '2026-10-12T10:00:00Z',
              },
            ],
          },
        ],
      };

      final status = VerificationStatusModel.fromJson(json);
      expect(status.level, 'IN_PROGRESS');
      expect(status.isVerified, false);
      expect(status.checks.length, 1);
      expect(status.checks.first.checkType, 'IDENTITY');
      expect(status.checks.first.documents.first.id, 'doc_001');
    });
  });
}
