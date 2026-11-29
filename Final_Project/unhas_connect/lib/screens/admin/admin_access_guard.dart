import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../theme/app_colors.dart';

class AdminAccessGuard extends StatefulWidget {
  const AdminAccessGuard({
    super.key,
    required this.currentUser,
    required this.adminService,
    required this.title,
    required this.builder,
  });

  final UserModel currentUser;
  final AdminService adminService;
  final String title;
  final WidgetBuilder builder;

  @override
  State<AdminAccessGuard> createState() => _AdminAccessGuardState();
}

class _AdminAccessGuardState extends State<AdminAccessGuard> {
  late final Stream<bool> _isAdminStream =
      widget.adminService.watchIsAdmin(widget.currentUser.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _isAdminStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: unhasBackground,
            appBar: AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              title: Text(
                widget.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            body: const Center(
              child: CircularProgressIndicator(color: unhasMaroon),
            ),
          );
        }

        if (snapshot.hasError) {
          return _UnauthorizedScaffold(
            title: widget.title,
            message: 'Gagal memverifikasi hak akses admin: ${snapshot.error}',
          );
        }

        if (snapshot.data != true) {
          return _UnauthorizedScaffold(
            title: widget.title,
            message:
                'Halaman ini hanya dapat diakses oleh akun dengan role admin.',
          );
        }

        return widget.builder(context);
      },
    );
  }
}

class _UnauthorizedScaffold extends StatelessWidget {
  const _UnauthorizedScaffold({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: unhasBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6E6EA)),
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
                    Icons.lock_outline_rounded,
                    color: unhasMaroon,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Akses Ditolak',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF25232B),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B6B76),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: unhasMaroon,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Kembali ke Beranda'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
