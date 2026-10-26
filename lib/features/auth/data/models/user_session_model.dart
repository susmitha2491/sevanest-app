import 'package:flutter/foundation.dart';

@immutable
class UserSessionModel {
  final String id;
  final String? deviceName;
  final String createdAt;
  final String? lastUsedAt;
  final String expiresAt;
  final bool current;

  const UserSessionModel({
    required this.id,
    this.deviceName,
    required this.createdAt,
    this.lastUsedAt,
    required this.expiresAt,
    required this.current,
  });

  factory UserSessionModel.fromJson(Map<String, dynamic> json) {
    return UserSessionModel(
      id: json['id'] as String? ?? '',
      deviceName: json['deviceName'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
      lastUsedAt: json['lastUsedAt'] as String?,
      expiresAt: json['expiresAt'] as String? ?? '',
      current: json['current'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'deviceName': deviceName,
    'createdAt': createdAt,
    'lastUsedAt': lastUsedAt,
    'expiresAt': expiresAt,
    'current': current,
  };
}
