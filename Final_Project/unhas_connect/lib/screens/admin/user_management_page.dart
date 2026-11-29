import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../theme/app_colors.dart';
import 'admin_access_guard.dart';

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({
    super.key,
    required this.currentUser,
    required this.adminService,
  });

  final UserModel currentUser;
  final AdminService adminService;

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  final _searchController = TextEditingController();
  late final Stream<List<UserModel>> _usersStream =
      widget.adminService.watchAllUsers();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UserModel> _filterUsers(List<UserModel> users) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return users;
    return users.where((user) {
      return user.name.toLowerCase().contains(q) ||
          user.email.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _toggleSuspension(UserModel user) async {
    final nextSuspended = !user.isSuspended;
    final actionLabel = nextSuspended ? 'Tangguhkan' : 'Aktifkan Kembali';
    final displayName = user.name.isNotEmpty ? user.name : user.email;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$actionLabel akun?'),
        content: Text(
          nextSuspended
              ? 'Akun "$displayName" akan dibatasi aksesnya dan tidak dapat masuk ke aplikasi.'
              : 'Akun "$displayName" akan diaktifkan kembali sehingga dapat mengakses aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              actionLabel,
              style: TextStyle(
                color: nextSuspended ? unhasMaroon : const Color(0xFF1E7E45),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await widget.adminService.setUserSuspended(
        adminUid: widget.currentUser.uid,
        targetUid: user.uid,
        suspended: nextSuspended,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              nextSuspended
                  ? 'Akun "$displayName" berhasil ditangguhkan'
                  : 'Akun "$displayName" berhasil diaktifkan kembali',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal memperbarui status akun: $e')),
        );
    }
  }

  void _showUserDetail(UserModel user) {
    final isProtected = user.isAdmin || user.uid == widget.currentUser.uid;
    final displayName = user.name.isNotEmpty ? user.name : 'Tanpa Nama';
    final academicInfo = _formatAcademicInfo(user);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9D9E0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFFFCE4E8),
                      child: Text(
                        displayName[0].toUpperCase(),
                        style: const TextStyle(
                          color: unhasMaroon,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF25232B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.email,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B6B76),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFE6E6EA)),
                const SizedBox(height: 14),
                _DetailRow(label: 'UID', value: user.uid),
                _DetailRow(
                  label: 'Role',
                  value: user.isAdmin ? 'Admin' : 'User',
                ),
                _DetailRow(
                  label: 'Status Akun',
                  value: user.isSuspended ? 'Ditangguhkan' : 'Aktif',
                ),
                if (academicInfo != null)
                  _DetailRow(label: 'Fakultas / Prodi', value: academicInfo),
                _DetailRow(
                  label: 'Terdaftar',
                  value: user.createdAt != null
                      ? _formatDateTime(user.createdAt!)
                      : '-',
                ),
                const SizedBox(height: 16),
                if (isProtected)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCE4E8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: unhasMaroon,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Akun admin dilindungi dan tidak dapat ditangguhkan.',
                            style: TextStyle(
                              fontSize: 13,
                              color: unhasMaroon,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _toggleSuspension(user);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: user.isSuspended
                            ? const Color(0xFF1E7E45)
                            : unhasMaroon,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        user.isSuspended
                            ? Icons.check_circle_outline_rounded
                            : Icons.block_rounded,
                        size: 20,
                      ),
                      label: Text(
                        user.isSuspended
                            ? 'Aktifkan Kembali'
                            : 'Tangguhkan Akun',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String? _formatAcademicInfo(UserModel user) {
    final parts = [
      if (user.faculty != null && user.faculty!.isNotEmpty) user.faculty!,
      if (user.major != null && user.major!.isNotEmpty) user.major!,
    ];
    if (parts.isEmpty) return null;
    return parts.join(' • ');
  }

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return AdminAccessGuard(
      currentUser: widget.currentUser,
      adminService: widget.adminService,
      title: 'Manajemen Pengguna',
      builder: (context) {
        return Scaffold(
          backgroundColor: unhasBackground,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: const Text(
              'Manajemen Pengguna',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau email pengguna...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9A97A2),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(Icons.search, color: unhasMaroon),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFE6E6EA)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFE6E6EA)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: unhasMaroon,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<List<UserModel>>(
                  stream: _usersStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: unhasMaroon),
                      );
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Gagal memuat daftar pengguna: ${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    final allUsers = snapshot.data ?? const <UserModel>[];
                    if (allUsers.isEmpty) {
                      return const Center(
                        child: Text('Belum ada pengguna terdaftar.'),
                      );
                    }

                    final filtered = _filterUsers(allUsers);
                    if (filtered.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                size: 44,
                                color: Color(0xFF9A97A2),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Pengguna tidak ditemukan',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                child: const Text(
                                  'Reset pencarian',
                                  style: TextStyle(color: unhasMaroon),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final user = filtered[index];
                        final academic = _formatAcademicInfo(user);
                        final displayName =
                            user.name.isNotEmpty ? user.name : 'Tanpa Nama';

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _showUserDetail(user),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFE6E6EA),
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: const Color(0xFFFCE4E8),
                                    child: Text(
                                      displayName[0].toUpperCase(),
                                      style: const TextStyle(
                                        color: unhasMaroon,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF25232B),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          user.email,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF6B6B76),
                                          ),
                                        ),
                                        if (academic != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            academic,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF6B6B76),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            _BadgeChip(
                                              label: user.isAdmin
                                                  ? 'Admin'
                                                  : 'User',
                                              backgroundColor: user.isAdmin
                                                  ? const Color(0xFFFCE4E8)
                                                  : const Color(0xFFEFEFF2),
                                              textColor: user.isAdmin
                                                  ? unhasMaroon
                                                  : const Color(0xFF25232B),
                                            ),
                                            _BadgeChip(
                                              label: user.isSuspended
                                                  ? 'Ditangguhkan'
                                                  : 'Aktif',
                                              backgroundColor: user.isSuspended
                                                  ? const Color(0xFFFDECEA)
                                                  : const Color(0xFFE8F5E9),
                                              textColor: user.isSuspended
                                                  ? const Color(0xFFC62828)
                                                  : const Color(0xFF1E7E45),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF9A97A2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF6B6B76),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF25232B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
