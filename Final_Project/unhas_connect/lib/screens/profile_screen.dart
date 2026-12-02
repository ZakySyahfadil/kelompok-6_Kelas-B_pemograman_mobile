
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/comment.dart';
import '../models/post.dart';
import '../models/user_model.dart';
import '../repositories/comment_repository.dart';
import '../repositories/post_repository.dart';
import '../services/user_service.dart';
import '../theme/app_colors.dart';
import '../widgets/comment_tile.dart';
import '../widgets/post_card.dart';
import 'edit_profile_screen.dart';

/// Komentar milik user beserta postingan tempat komentar itu ditulis.
class UserReply {
  const UserReply({
    required this.post,
    required this.comment,
  });

  final Post post;
  final Comment comment;
}

/// Fungsi untuk memuat balasan pengguna.
/// Bisa diganti dengan fungsi dummy saat widget testing.
typedef ProfileRepliesLoader = Future<List<UserReply>> Function(
  String uid,
  List<Post> posts,
);

/// Isi tab "Profil" di navbar bawah (bukan halaman terpisah),
/// sehingga navbar tetap terlihat seperti Threads / Instagram.
class ProfileTab extends StatefulWidget {
  const ProfileTab({
    super.key,
    required this.uid,
    required this.posts,
    required this.postRepository,
    required this.commentRepository,
    required this.onOpenPost,
    this.userStream,
    this.repliesLoader,
  });

  final String uid;
  final List<Post> posts;
  final PostRepository postRepository;
  final CommentRepository commentRepository;
  final void Function(Post post) onOpenPost;

  // Dependency tambahan untuk testing.
  final Stream<UserModel?>? userStream;
  final ProfileRepliesLoader? repliesLoader;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  static const _grey = Color(0xFF6B6B76);

  late final Stream<UserModel?> _userStream =
      widget.userStream ?? UserService().watchUser(widget.uid);

  int _tab = 0; // 0 = Postingan, 1 = Balasan
  late Future<List<UserReply>> _repliesFuture;
  late String _signature;

  String _signatureOf(List<Post> posts) =>
      posts.map((p) => '${p.id}:${p.commentCount}').join(',');

  @override
  void initState() {
    super.initState();
    _signature = _signatureOf(widget.posts);
    _repliesFuture = _loadReplies();
  }

  @override
  void didUpdateWidget(covariant ProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Muat ulang balasan hanya jika daftar postingan atau jumlah
    // komentarnya berubah (bukan setiap ada like).
    final signature = _signatureOf(widget.posts);

    if (signature != _signature) {
      _signature = signature;
      _repliesFuture = _loadReplies();
    }
  }

  Future<List<UserReply>> _loadReplies() async {
    // Gunakan loader dummy jika disediakan oleh widget test.
    if (widget.repliesLoader != null) {
      return widget.repliesLoader!(widget.uid, widget.posts);
    }

    // Perilaku normal aplikasi tetap menggunakan Firestore.
    final firestore = FirebaseFirestore.instance;

    final results = await Future.wait(
      widget.posts.where((p) => p.commentCount > 0).map((post) async {
        final snap = await firestore
            .collection('posts')
            .doc(post.id)
            .collection('comments')
            .where('authorId', isEqualTo: widget.uid)
            .get();

        return snap.docs
            .map(
              (d) => UserReply(
                post: post,
                comment: Comment.fromFirestore(d.id, d.data()),
              ),
            )
            .toList();
      }),
    );

    final all = results.expand((list) => list).toList()
      ..sort(
        (a, b) => b.comment.createdAt.compareTo(a.comment.createdAt),
      );

    return all;
  }

  Future<void> _deleteReply(UserReply reply) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus balasan?'),
        content: const Text('Balasan ini akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: unhasMaroon),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await widget.commentRepository.deleteComment(
        reply.post.id,
        reply.comment.id,
      );

      if (!mounted) return;

      setState(() => _repliesFuture = _loadReplies());
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  String _snippet(String text) =>
      text.length > 60 ? '${text.substring(0, 60)}...' : text;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _userStream,
      builder: (context, snapshot) {
        final user = snapshot.data;

        if (user == null) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: unhasMaroon),
            );
          }

          return const Center(child: Text('Gagal memuat profil.'));
        }

        final myPosts =
            widget.posts.where((p) => p.authorId == widget.uid).toList();

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _buildHeader(user, myPosts.length),
            _buildTabBar(),
            if (_tab == 0) ..._buildPosts(myPosts) else _buildReplies(),
          ],
        );
      },
    );
  }

  Widget _buildHeader(UserModel user, int postCount) {
    final affiliation = [
      if (user.faculty != null) user.faculty!,
      if (user.major != null) user.major!,
    ].join(' • ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2B1B3D),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: const TextStyle(color: _grey),
                    ),
                    if (affiliation.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        affiliation,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: unhasMaroon,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ProfileAvatar(
                photoBase64: user.photoBase64,
                radius: 38,
              ),
            ],
          ),
          if (user.bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              user.bio,
              style: const TextStyle(fontSize: 15, height: 1.35),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '$postCount postingan',
            style: const TextStyle(color: _grey),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.black,
                side: const BorderSide(color: Color(0xFFCFCFD6)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditProfileScreen(user: user),
                  ),
                );
              },
              child: const Text(
                'Edit profil',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Row(
      children: [
        _tabItem('Postingan', 0),
        _tabItem('Balasan', 1),
      ],
    );
  }

  Widget _tabItem(String label, int index) {
    final selected = _tab == index;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? unhasMaroon : const Color(0xFFE6E6EA),
                width: selected ? 2 : 1,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? Colors.black : _grey,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPosts(List<Post> myPosts) {
    if (myPosts.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 48),
          child: Center(
            child: Text('Belum ada postingan'),
          ),
        ),
      ];
    }

    return myPosts
        .map(
          (post) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: PostCard(
              key: ValueKey('mine-${post.id}'),
              post: post,
              repository: widget.postRepository,
              currentUserId: widget.uid,
              onCommentTap: () => widget.onOpenPost(post),
            ),
          ),
        )
        .toList();
  }

  Widget _buildReplies() {
    return FutureBuilder<List<UserReply>>(
      future: _repliesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 48),
            child: Center(
              child: CircularProgressIndicator(color: unhasMaroon),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.only(top: 48),
            child: Center(
              child: Text('Gagal memuat balasan'),
            ),
          );
        }

        final replies = snapshot.data ?? const <UserReply>[];

        if (replies.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(top: 48),
            child: Center(
              child: Text('Belum ada balasan'),
            ),
          );
        }

        return Column(
          children: replies
              .map(
                (reply) => InkWell(
                  onTap: () => widget.onOpenPost(reply.post),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Membalas ${reply.post.authorName}: '
                          '${_snippet(reply.post.content)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _grey,
                          ),
                        ),
                        CommentTile(
                          comment: reply.comment,
                          isMine: true,
                          onDelete: () => _deleteReply(reply),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  final String photoBase64;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.photoBase64,
    this.radius = 56,
  });

  @override
  Widget build(BuildContext context) {
    ImageProvider? image;

    if (photoBase64.isNotEmpty) {
      try {
        image = MemoryImage(base64Decode(photoBase64));
      } catch (_) {
        image = null;
      }
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: unhasMaroon,
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFFCE4E8),
        backgroundImage: image,
        child: image == null
            ? Icon(
                Icons.person,
                size: radius,
                color: unhasMaroon,
              )
            : null,
      ),
    );
  }
}
