import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;
<<<<<<< HEAD
  final String faculty;
  final String major;
  final String bio;
  final String photoBase64; // foto profil (base64), kosong jika belum ada
=======
  final String? faculty;
  final String? major;
  final bool isSuspended;
>>>>>>> ad83201c05d8ae5e17e85f748c21ddb1b426a07e
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
<<<<<<< HEAD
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
=======
    this.faculty,
    this.major,
    this.isSuspended = false,
    this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  factory UserModel.fromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final rawFaculty = data['faculty'] ?? data['fakultas'];
    final rawMajor = data['major'] ?? data['programStudi'] ?? data['prodi'];

    return UserModel(
      uid: (data['uid'] as String?)?.isNotEmpty == true
          ? data['uid'] as String
          : (documentId ?? ''),
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      role: (data['role'] as String?) ?? 'user',
      faculty: rawFaculty is String && rawFaculty.trim().isNotEmpty
          ? rawFaculty.trim()
          : null,
      major: rawMajor is String && rawMajor.trim().isNotEmpty
          ? rawMajor.trim()
          : null,
      isSuspended: data['isSuspended'] == true,
>>>>>>> ad83201c05d8ae5e17e85f748c21ddb1b426a07e
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
<<<<<<< HEAD
      'faculty': faculty,
      'major': major,
      'bio': bio,
      'photoBase64': photoBase64,
=======
      if (faculty != null) 'faculty': faculty,
      if (major != null) 'major': major,
      'isSuspended': isSuspended,
>>>>>>> ad83201c05d8ae5e17e85f748c21ddb1b426a07e
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
