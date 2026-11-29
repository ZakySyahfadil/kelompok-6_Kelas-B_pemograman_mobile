import 'package:flutter/material.dart';

import '../../models/post.dart';
import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/time_ago.dart';
import 'admin_access_guard.dart';
import 'post_moderation_page.dart';
import 'user_management_page.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    super.key,
    required this.currentUser,
    required this.adminService,
  });

  final UserModel currentUser;
  final AdminService adminService;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  late Future<AdminDashboardSummary> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = widget.adminService.getDashboardSummary();
  }

  Future<void> _reload() async {
    final next = widget.adminService.getDashboardSummary();
    setState(() {
      _summaryFuture = next;
    });
    await next;
  }

  Future<void> _openUsers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserManagementPage(
          currentUser: widget.currentUser,
          adminService: widget.adminService,
        ),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _openModeration() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostModerationPage(
          currentUser: widget.currentUser,
          adminService: widget.adminService,
        ),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return AdminAccessGuard(
      currentUser: widget.currentUser,
      adminService: widget.adminService,
      title: 'Admin Dashboard',
      builder: (context) {
        return Scaffold(
          backgroundColor: unhasBackground,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            leading: IconButton(
              tooltip: 'Kembali ke Beranda',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: const Text(
              'Admin Dashboard',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                tooltip: 'Muat ulang statistik',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _reload,
              ),
            ],
          ),
          body: RefreshIndicator(
            color: unhasMaroon,
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _AdminIdentityCard(user: widget.currentUser),
                const SizedBox(height: 16),
                FutureBuilder<AdminDashboardSummary>(
                  future: _summaryFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const _LoadingCard();
                    }
                    if (snapshot.hasError) {
                      return _ErrorCard(
                        message:
                            'Gagal memuat statistik Firestore: ${snapshot.error}',
                        onRetry: _reload,
                      );
                    }
                    final summary = snapshot.data;
                    if (summary == null) {
                      return _ErrorCard(
                        message: 'Data ringkasan admin tidak tersedia.',
                        onRetry: _reload,
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: 'Total Pengguna',
                                value: '${summary.totalUsers}',
                                subtitle: summary.suspendedUsers > 0
                                    ? '${summary.suspendedUsers} ditangguhkan'
                                    : 'Semua akun aktif',
                                icon: Icons.people_outline_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatCard(
                                label: 'Total Postingan',
                                value: '${summary.totalPosts}',
                                subtitle: 'Koleksi posts',
                                icon: Icons.article_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Menu Administrasi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF25232B),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _NavActionCard(
                          icon: Icons.manage_accounts_outlined,
                          title: 'Manajemen Pengguna',
                          subtitle:
                              'Lihat daftar akun, cari pengguna, dan kelola status penangguhan',
                          onTap: _openUsers,
                        ),
                        const SizedBox(height: 10),
                        _NavActionCard(
                          icon: Icons.fact_check_outlined,
                          title: 'Moderasi Postingan',
                          subtitle:
                              'Pantau postingan seluruh pengguna dan hapus konten bermasalah',
                          onTap: _openModeration,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Ringkasan Aktivitas Terbaru',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF25232B),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _RecentActivitySection(posts: summary.recentPosts),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AdminIdentityCard extends StatelessWidget {
  const _AdminIdentityCard({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final displayName = user.name.isNotEmpty ? user.name : 'Administrator';
    final initial = displayName[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E6EA)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFFFCE4E8),
            child: Text(
              initial,
              style: const TextStyle(
                color: unhasMaroon,
                fontWeight: FontWeight.bold,
                fontSize: 18,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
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
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFCE4E8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_user, size: 14, color: unhasMaroon),
                SizedBox(width: 4),
                Text(
                  'ADMIN',
                  style: TextStyle(
                    color: unhasMaroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E6EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFCE4E8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: unhasMaroon, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Color(0xFF25232B),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF25232B),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B6B76),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavActionCard extends StatelessWidget {
  const _NavActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6E6EA)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFCE4E8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: unhasMaroon, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF25232B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B6B76),
                      height: 1.35,
                    ),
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
    );
  }
}

class _RecentActivitySection extends StatelessWidget {
  const _RecentActivitySection({required this.posts});

  final List<Post> posts;

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6E6EA)),
        ),
        child: const Center(
          child: Text(
            'Belum ada aktivitas postingan di Firestore.',
            style: TextStyle(color: Color(0xFF6B6B76), fontSize: 14),
          ),
        ),
      );
    }

    return Column(
      children: posts.map((post) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6E6EA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        post.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Color(0xFF25232B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCE4E8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        post.category,
                        style: const TextStyle(
                          color: unhasMaroon,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  post.content.isNotEmpty ? post.content : '(Postingan media)',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF25232B),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  timeAgo(post.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B6B76),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E6EA)),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: unhasMaroon),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E6EA)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, color: unhasMaroon, size: 32),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Color(0xFF6B6B76)),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, color: unhasMaroon),
            label: const Text(
              'Coba Lagi',
              style: TextStyle(color: unhasMaroon),
            ),
          ),
        ],
      ),
    );
  }
}
