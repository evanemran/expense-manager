import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.currency,
    required this.authProvider,
    this.email,
    this.displayName,
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String currency;
  final String authProvider;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Provider label for the More hub. Never a fake email.
  String get providerLabel {
    switch (authProvider) {
      case 'google':
        return 'Google';
      case 'apple':
        return 'Apple';
      case 'password':
        return 'Email';
      default:
        return authProvider.isEmpty ? 'Signed in' : authProvider;
    }
  }

  String get avatarLetter {
    final source = (displayName ?? email ?? providerLabel).trim();
    if (source.isEmpty) return 'U';
    return source.substring(0, 1).toUpperCase();
  }

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserProfile(
      uid: doc.id,
      currency: (data['currency'] as String?) ?? 'USD',
      authProvider: (data['authProvider'] as String?) ?? '',
      email: data['email'] as String?,
      displayName: data['displayName'] as String?,
      photoUrl: data['photoUrl'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
