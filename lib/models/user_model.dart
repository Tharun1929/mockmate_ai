import 'package:flutter/material.dart';

enum UserRole {
  student,
  jobseeker,
  professional,
}

class UserModel {
  final String uid;
  final String email;
  final String? displayName;
  final String? photoURL;
  final UserRole role;
  final DateTime createdAt;
  final DateTime lastLoginAt;

  UserModel({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoURL,
    required this.role,
    required this.createdAt,
    required this.lastLoginAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'],
      photoURL: map['photoURL'],
      role: UserRole.values.firstWhere(
        (role) => role.toString() == 'UserRole.${map['role']}',
        orElse: () => UserRole.student,
      ),
      createdAt: DateTime.parse(map['createdAt']),
      lastLoginAt: DateTime.parse(map['lastLoginAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoURL': photoURL,
      'role': role.toString().split('.').last,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoURL,
    UserRole? role,
    DateTime? createdAt,
    DateTime? lastLoginAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoURL: photoURL ?? this.photoURL,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.jobseeker:
        return 'Job Seeker';
      case UserRole.professional:
        return 'Professional';
    }
  }

  String get description {
    switch (this) {
      case UserRole.student:
        return 'I\'m a student looking to improve my skills';
      case UserRole.jobseeker:
        return 'I\'m actively looking for job opportunities';
      case UserRole.professional:
        return 'I\'m a working professional';
    }
  }

  IconData get icon {
    switch (this) {
      case UserRole.student:
        return Icons.school;
      case UserRole.jobseeker:
        return Icons.work;
      case UserRole.professional:
        return Icons.business;
    }
  }
}
