import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/firestore_schema.dart';
import 'user_role.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    required this.city,
    required this.state,
    this.createdAt,
    this.updatedAt,
    this.termsVersion,
    this.termsAcceptedAt,
  });
  final String uid, fullName, email, city, state;
  final UserRole role;
  final DateTime? createdAt, updatedAt;

  /// Versão dos Termos/Política aceita e quando (`null` se desconhecida).
  final String? termsVersion;
  final DateTime? termsAcceptedAt;

  factory UserProfile.fromMap(Map<String, dynamic> data) => UserProfile(
    uid: data[UserFields.uid] as String,
    fullName: data[UserFields.fullName] as String,
    email: data[UserFields.email] as String,
    role: UserRole.values.byName(data[UserFields.role] as String),
    city: data[CommonFields.city] as String,
    state: data[CommonFields.state] as String,
    createdAt: (data[CommonFields.createdAt] as Timestamp?)?.toDate(),
    updatedAt: (data[CommonFields.updatedAt] as Timestamp?)?.toDate(),
    termsVersion: data[UserFields.termsVersion] as String?,
    termsAcceptedAt: (data[UserFields.termsAcceptedAt] as Timestamp?)?.toDate(),
  );

  String get initials => fullName
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((word) => word.isEmpty ? '' : word[0])
      .join()
      .toUpperCase();
}
