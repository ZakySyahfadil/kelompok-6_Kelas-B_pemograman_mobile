import 'package:flutter/material.dart';

import '../../models/post.dart';
import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/time_ago.dart';
import 'admin_access_guard.dart';

class PostModerationPage extends StatefulWidget {
  const PostModerationPage({
    super.key,
    required this.currentUser,
    required this.adminService,
  });

  final UserModel currentUser;
  final AdminService adminService;

  @override
  State<PostModerationPage> createState() => _PostModerationPageState();
}

class _PostModerationPageState extends State<PostModerationPage> {
  late final Stream<List<Post>> _postsStream =
      widget.adminService.watchAllPosts();
  final Set<String> _deletingIds = <String>{};

  Future<void> _confirmAndDelete(Post post) async {
    final preview = post.content.trim().isNotEmpty
        ? post.content.trim()
        : '(Postingan media)';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus postingan ini?'),
        content: Text(
          'Postingan oleh ${post.authorName}:\n\n"$preview"\n\nTindakan ini akan menghapus postingan dari Firestore secara permanen.',
          maxLines: 6,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: unhasMaroon,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _deletingIds.add(post.id));
    try {
      await widget.adminService.deletePost(
        adminUid: widget.currentUser.uid,
        postId: post.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Postingan berhasil dihapus')),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal menghapus postingan: $e')),
        );
    } finally {
      if (mounted) {
        setState(() => _deletingIds.remove(post.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminAccessGuard(
      currentUser: widget.currentUser,
      adminService: widget.adminService,
      title: 'Moderasi Postingan',
      builder: (context) {
        return Scaffold(
          backgroundColor: unhasBackground,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: const Text(
              'Moderasi Postingan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: StreamBuilder<List<Post>>(
            stream: _postsStream,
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
                      'Gagal memuat postingan Firestore: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final posts = snapshot.data ?? const <Post>[];
              if (posts.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          size: 44,
                          color: Color(0xFF9A97A2),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Belum ada postingan di Firestore',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF25232B),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: posts.length,
                itemBuilder: (context, index) {
                  final post = posts[index];
                  final isDeleting = _deletingIds.contains(post.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ModerationPostCard(
                      post: post,
                      isDeleting: isDeleting,
                      onDelete: () => _confirmAndDelete(post),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _ModerationPostCard extends StatelessWidget {
  const _ModerationPostCard({
    required this.post,
    required this.isDeleting,
    required this.onDelete,
  });

  final Post post;
  final bool isDeleting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    const grey = Color(0xFF6B6B76);
    final hasAcademic = post.faculty.isNotEmpty || post.major.isNotEmpty;
    final academicText = [
      if (post.faculty.isNotEmpty) post.faculty,
      if (post.major.isNotEmpty) post.major,
    ].join(' • ');

    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFFCE4E8),
                child: Text(
                  post.authorName.isNotEmpty
                      ? post.authorName[0].toUpperCase()
                      : '?',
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF25232B),
                      ),
                    ),
                    if (hasAcademic)
                      Text(
                        academicText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: grey),
                      ),
                    Text(
                      timeAgo(post.createdAt),
                      style: const TextStyle(fontSize: 12.5, color: grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCE4E8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  post.category,
                  style: const TextStyle(
                    color: unhasMaroon,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (post.content.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              post.content,
              style: const TextStyle(
                fontSize: 15,
                height: 1.4,
                color: Color(0xFF25232B),
              ),
            ),
          ],
          if (post.imageUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                post.imageUrl!,
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    height: 180,
                    color: const Color(0xFFEFEFF2),
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(color: unhasMaroon),
                  );
                },
                errorBuilder: (context, error, stack) {
                  return Container(
                    height: 180,
                    color: const Color(0xFFEFEFF2),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: grey,
                    ),
                  );
                },
              ),
            ),
          ],
          const Divider(height: 24, color: Color(0xFFE6E6EA)),
          Row(
            children: [
              const Icon(Icons.favorite_border, size: 18, color: grey),
              const SizedBox(width: 4),
              Text(
                '${post.likeCount}',
                style: const TextStyle(fontSize: 13, color: grey),
              ),
              const SizedBox(width: 14),
              const Icon(Icons.chat_bubble_outline, size: 18, color: grey),
              const SizedBox(width: 4),
              Text(
                '${post.commentCount}',
                style: const TextStyle(fontSize: 13, color: grey),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: isDeleting ? null : onDelete,
                style: TextButton.styleFrom(
                  foregroundColor: unhasMaroon,
                  backgroundColor: const Color(0xFFFCE4E8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: unhasMaroon,
                        ),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(
                  isDeleting ? 'Menghapus...' : 'Hapus Postingan',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
