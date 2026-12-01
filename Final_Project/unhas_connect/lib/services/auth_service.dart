
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String unhasEmailDomain = 'student.unhas.ac.id';

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ==========================================
  // VALIDASI EMAIL MAHASISWA UNHAS
  // ==========================================

  bool isValidUnhasEmail(String email) {
    final normalizedEmail = email.trim().toLowerCase();

    return RegExp(
      r'^[a-z0-9._%+-]+@student\.unhas\.ac\.id$',
    ).hasMatch(normalizedEmail);
  }

  // ==========================================
  // REGISTER
  // ==========================================

  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (!isValidUnhasEmail(normalizedEmail)) {
      throw FirebaseAuthException(
        code: 'invalid-unhas-email',
        message: 'Gunakan email resmi mahasiswa Unhas.',
      );
    }

    UserCredential? credential;

    try {
      debugPrint('REGISTER 1: Membuat akun Authentication');

      credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Akun gagal dibuat.',
        );
      }

      debugPrint('REGISTER 2: Akun berhasil dibuat: ${user.uid}');

      // Membuat profil pengguna di Firestore.
      debugPrint('REGISTER 3: Menyimpan profil ke Firestore');

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name.trim(),
        'email': normalizedEmail,
        'role': 'user',
        'emailVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      debugPrint('REGISTER 4: Profil berhasil disimpan');

      // Mengirim email verifikasi.
      debugPrint('REGISTER 5: Mengirim email verifikasi');

      await user.sendEmailVerification();

      debugPrint('REGISTER 6: Permintaan email verifikasi berhasil');

      return credential;
    } catch (e, stackTrace) {
      debugPrint('REGISTER ERROR: $e');
      debugPrint('REGISTER STACKTRACE: $stackTrace');

      rethrow;
    } finally {
      // Logout setelah proses registrasi selesai.
      // AuthWrapper tidak boleh melakukan logout bersamaan.
      debugPrint('REGISTER 7: Memulai logout');

      try {
        if (_auth.currentUser != null) {
          await _auth.signOut();
        }
      } catch (e) {
        debugPrint('REGISTER LOGOUT ERROR: $e');
      }

      debugPrint('REGISTER 8: Proses registrasi selesai');
    }
  }

  // ==========================================
  // LOGIN
  // ==========================================

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (!isValidUnhasEmail(normalizedEmail)) {
      throw FirebaseAuthException(
        code: 'invalid-unhas-email',
        message: 'Gunakan email resmi mahasiswa Unhas.',
      );
    }

    debugPrint('LOGIN 1: Memulai autentikasi');

    final credential = await _auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Akun tidak ditemukan.',
      );
    }

    debugPrint('LOGIN 2: Memperbarui status akun');

    await user.reload();

    final refreshedUser = _auth.currentUser;

    debugPrint('LOGIN EMAIL: ${refreshedUser?.email}');
    debugPrint('LOGIN EMAIL VERIFIED: ${refreshedUser?.emailVerified}');

    // Memastikan email sudah diverifikasi.
    if (refreshedUser == null ||
        !refreshedUser.emailVerified ||
        !isValidUnhasEmail(refreshedUser.email ?? '')) {
      await _auth.signOut();

      throw FirebaseAuthException(
        code: 'email-not-verified',
        message: 'Email kamu belum diverifikasi.',
      );
    }

    debugPrint('LOGIN 3: Email berhasil diverifikasi');

    return credential;
  }

  // ==========================================
  // KIRIM ULANG EMAIL VERIFIKASI
  // ==========================================

  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (!isValidUnhasEmail(normalizedEmail)) {
      throw FirebaseAuthException(
        code: 'invalid-unhas-email',
        message: 'Gunakan email resmi mahasiswa Unhas.',
      );
    }

    final credential = await _auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    try {
      await credential.user!.reload();

      final user = _auth.currentUser;

      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
        );
      }

      if (user.emailVerified) {
        throw FirebaseAuthException(
          code: 'email-already-verified',
          message: 'Email sudah diverifikasi.',
        );
      }

      await user.sendEmailVerification();

      debugPrint('RESEND: Permintaan email verifikasi berhasil');
    } finally {
      if (_auth.currentUser != null) {
        await _auth.signOut();
      }
    }
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> logout() async {
    await _auth.signOut();
  }
}
