import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Mengambil data pengguna berdasarkan UID
  Future<UserModel?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return UserModel.fromFirestore(doc.data()!, documentId: doc.id);
  }

  // Mengamati perubahan data pengguna secara real-time
  Stream<UserModel?> watchUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return null;
      }

      return UserModel.fromFirestore(doc.data()!, documentId: doc.id);
    });
  }

  // Memperbarui nama saja (versi lama)
  Future<void> updateUser({
    required String uid,
    required String name,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'name': name,
    });
  }

  // Memperbarui profil (Anggota 2).
  // Hanya field yang diizinkan; uid, email, dan role TIDAK disentuh.
  Future<void> updateProfile({
    required String uid,
    required String name,
    required String faculty,
    required String major,
    required String bio,
    String? photoBase64,
  }) async {
    final data = <String, dynamic>{
      'name': name,
      'faculty': faculty,
      'major': major,
      'bio': bio,
    };
    if (photoBase64 != null) {
      data['photoBase64'] = photoBase64;
    }
    await _firestore.collection('users').doc(uid).update(data);
  }

  // Memeriksa apakah pengguna merupakan admin
  Future<bool> isAdmin(String uid) async {
    final user = await getUser(uid);
    return user?.role == 'admin';
  }
}
