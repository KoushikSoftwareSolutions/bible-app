import 'package:cloud_firestore/cloud_firestore.dart';

class User {
  final String phoneNumber;
  final DateTime createdAt;
  final DateTime lastLogin;

  User({
    required this.phoneNumber,
    required this.createdAt,
    required this.lastLogin,
  });

  Map<String, dynamic> toMap() {
    return {
      'phoneNumber': phoneNumber,
      'createdAt': createdAt,
      'lastLogin': lastLogin,
    };
  }

  static User fromMap(Map<String, dynamic> map) {
    return User(
      phoneNumber: map['phoneNumber'],
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      lastLogin: (map['lastLogin'] as Timestamp).toDate(),
    );
  }
}
