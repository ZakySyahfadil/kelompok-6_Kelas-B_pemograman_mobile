import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String faculty;
  final String major;
  final String bio;
  final String photoBase64; // foto profil (base64), kosong jika belum ada
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.faculty = '',
    this.major = '',
    this.bio = '',
    this.photoBase64 = '',
    this.createdAt,
  });

  factory UserModel.fromFirestore(Map<String, dynamic> data) {
    return UserModel(
      uid: data['uid'] ?? '',
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'user',
      faculty: data['faculty'] ?? '',
      major: data['major'] ?? '',
      bio: data['bio'] ?? '',
      photoBase64: data['photoBase64'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'faculty': faculty,
      'major': major,
      'bio': bio,
      'photoBase64': photoBase64,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
