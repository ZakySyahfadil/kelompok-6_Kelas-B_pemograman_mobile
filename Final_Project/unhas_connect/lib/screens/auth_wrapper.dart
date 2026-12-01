
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/post_repository.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../theme/app_colors.dart';
import 'login_screen.dart';
import 'home_page.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key, this.postRepository});

  final PostRepository? postRepository;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final user = authSnapshot.data;

        // Belum login: tampilkan halaman login.
        if (user == null) {
          return const LoginScreen();
        }

        // Email belum diverifikasi: tetap tampilkan LoginScreen.
        // Jangan tampilkan loading screen atau mengganti halaman.
        // Ini menjaga LoginScreen tetap aktif sehingga bisa
        // menampilkan notifikasi dari AuthService.
        if (!user.emailVerified) {
          return const LoginScreen();
        }

        // Pastikan hanya email mahasiswa Unhas yang dapat masuk.
        if (!AuthService().isValidUnhasEmail(user.email ?? '')) {
          return const LoginScreen();
        }

        // Email sudah terverifikasi: lanjutkan ke pemeriksaan profil.
        return UserDataWrapper(
          uid: user.uid,
          postRepository: postRepository,
        );
      },
    );
  }
}

// ==========================================
// USER DATA WRAPPER
// ==========================================

class UserDataWrapper extends StatelessWidget {
  final String uid;
  final PostRepository? postRepository;

  const UserDataWrapper({
    super.key,
    required this.uid,
    this.postRepository,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: UserService().watchUser(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text(
                'Gagal mengambil data pengguna: ${snapshot.error}',
              ),
            ),
          );
        }

        final userData = snapshot.data;

        if (userData == null) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Data profil pengguna tidak ditemukan.',
              ),
            ),
          );
        }

        if (userData.isSuspended) {
          return const _SuspendedAccountScreen();
        }

        return HomePage(
          currentUser: userData,
          postRepository: postRepository,
        );
      },
    );
  }
}

// ==========================================
// SUSPENDED ACCOUNT SCREEN
// ==========================================

class _SuspendedAccountScreen extends StatelessWidget {
  const _SuspendedAccountScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: unhasBackground,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE6E6EA),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFCE4E8),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.block_rounded,
                        color: unhasMaroon,
                        size: 36,
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Akun Ditangguhkan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF25232B),
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Akun Anda sedang ditangguhkan oleh administrator '
                      'sehingga tidak dapat mengakses UNHAS CONNECT.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: Color(0xFF6B6B76),
                      ),
                    ),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () => AuthService().logout(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: unhasMaroon,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 20,
                        ),
                        label: const Text(
                          'Keluar',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
