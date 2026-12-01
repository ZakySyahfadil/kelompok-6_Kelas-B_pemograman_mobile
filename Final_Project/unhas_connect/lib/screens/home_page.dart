  import 'package:flutter/material.dart';
  import 'package:firebase_auth/firebase_auth.dart';
  
  import '../repositories/post_repository.dart';
  import '../repositories/comment_repository.dart';
  import '../models/post.dart';
  import '../models/user_model.dart';
  import '../services/admin_service.dart';
  import '../services/auth_service.dart';
  import '../theme/app_colors.dart';
  import '../widgets/app_logo.dart';
  import '../widgets/post_card.dart';
  import 'admin/admin_dashboard_page.dart';
  import 'explore_page.dart';
  import 'post_detail_page.dart';
  import 'profile_screen.dart';
  import 'create_post_page.dart';
  
  class HomePage extends StatefulWidget {
    const HomePage({
      super.key,
      this.postRepository,
      this.currentUser,
      this.adminService,
      this.currentUserId,
    });
  
    final PostRepository? postRepository;
    final UserModel? currentUser;
    final AdminService? adminService;
    final String? currentUserId;
  
    @override
    State<HomePage> createState() => _HomePageState();
  }
  
  class _HomePageState extends State<HomePage> {
    late final CommentRepository _commentRepository =
        FirestoreCommentRepository();
  
    late final PostRepository _postRepository =
        widget.postRepository ?? FirestorePostRepository();
  
    String get _currentUserId =>
        widget.currentUserId ?? FirebaseAuth.instance.currentUser?.uid ?? '';
  
    // Dibuat sekali di sini, jangan di dalam build()
    late final Stream<List<Post>> _postsStream = _postRepository.watchPosts();
  
    static const _categories = [
      'Untukmu',
      'Terbaru',
      'Akademik',
      'Event',
      'Organisasi',
      'Jual Beli',
      'Lost & Found',
      'Lainnya',
    ];
  
    String _selected = 'Untukmu';
    int _currentIndex = 0;
  
    List<Post> _filter(List<Post> all) {
      switch (_selected) {
        case 'Untukmu':
          return all;
  
        case 'Terbaru':
          return [...all]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  
        case 'Lainnya':
          return all.where((p) => p.category.trim().isEmpty).toList();
  
        default:
          return all.where((p) => p.category == _selected).toList();
      }
    }
  
    void _showSoon(String text) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  
    Future<void> _openCreatePost() async {
      final created = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => CreatePostPage(
            postRepository: _postRepository,
            currentUser: widget.currentUser,
          ),
        ),
      );
  
      if (created == true && mounted) {
        _showSoon('Postingan berhasil dibuat');
      }
    }
  
    Future<void> _logout() async {
      try {
        await AuthService().logout();
      } catch (e) {
        if (!mounted) return;
        _showSoon('Gagal logout: $e');
      }
    }
  
    Future<void> _refresh() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) setState(() {});
    }
  
    void _openPostDetail(Post post) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PostDetailPage(
            post: post,
            repository: _commentRepository,
            postRepository: _postRepository,
            currentUserId: _currentUserId,
            currentUserName: widget.currentUser?.name ?? 'Pengguna',
          ),
        ),
      );
    }
  
    void _openAdminDashboard() {
      final user = widget.currentUser;
      if (user == null || !user.isAdmin || user.isSuspended) {
        _showSoon('Akses ditolak: halaman ini hanya untuk admin');
        return;
      }
  
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AdminDashboardPage(
            currentUser: user,
            adminService: widget.adminService ?? FirestoreAdminService(),
          ),
        ),
      );
    }
  
    Widget _buildFeedBody(List<Post> allPosts) {
      final posts = _filter(allPosts);
      return Column(
        children: [
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final category = _categories[i];
                final selected = category == _selected;
                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: unhasMaroon,
                  backgroundColor: const Color(0xFFEFEFF2),
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                  onSelected: (_) => setState(() => _selected = category),
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: unhasMaroon,
              onRefresh: _refresh,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: posts.isEmpty ? 2 : posts.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _PostComposer(onTap: _openCreatePost),
                    );
                  }
  
                  if (posts.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Center(
                        child: Text('Belum ada postingan di kategori ini'),
                      ),
                    );
                  }
  
                  final post = posts[i - 1];
  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PostCard(
                      key: ValueKey(post.id),
                      post: post,
                      repository: _postRepository,
                      currentUserId: _currentUserId,
                      onCommentTap: () => _openPostDetail(post),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      );
    }
  
    @override
    Widget build(BuildContext context) {
      return Scaffold(
        // AppBar: logo + judul + menu titik tiga
        appBar: AppBar(
          toolbarHeight: 68,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          titleSpacing: 16,
          title: Row(
            children: [
              const AppLogo(size: 38),
              const SizedBox(width: 12),
              Container(width: 1.5, height: 38, color: unhasMaroon),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'UNHAS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: Color(0xFF2B1B3D),
                    ),
                  ),
                  Text(
                    'CONNECT',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: unhasMaroon,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            if (widget.currentUser?.isAdmin == true &&
                widget.currentUser?.isSuspended != true)
              IconButton(
                tooltip: 'Admin Panel',
                icon: const Icon(
                  Icons.verified_user_outlined,
                  color: unhasMaroon,
                ),
                onPressed: _openAdminDashboard,
              ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'Logout') {
                  _logout();
                } else {
                  _showSoon('$value belum dibuat');
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'Pengaturan', child: Text('Pengaturan')),
                PopupMenuItem(value: 'Logout', child: Text('Logout')),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
  
        // ===== Body: Beranda | Explore =====
        body: StreamBuilder<List<Post>>(
          stream: _postsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: unhasMaroon),
              );
            }
  
            if (snapshot.hasError) {
              return const Center(child: Text('Gagal memuat postingan'));
            }
  
            final posts = snapshot.data ?? const <Post>[];
  
            return IndexedStack(
              index: _currentIndex,
              children: [
                _buildFeedBody(posts),
                ExplorePage(
                  posts: posts,
                  repository: _postRepository,
                  currentUserId: _currentUserId,
                  onCommentTap: _openPostDetail,
                ),
                ProfileTab(
                  uid: _currentUserId,
                  posts: posts,
                  postRepository: _postRepository,
                  commentRepository: _commentRepository,
                  onOpenPost: _openPostDetail,
                ),
              ],
            );
          },
        ),
  
        // ===== Tombol tambah postingan =====
        floatingActionButton: _currentIndex == 0
            ? FloatingActionButton(
                backgroundColor: unhasMaroon,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                onPressed: _openCreatePost,
                child: const Icon(Icons.add, size: 32),
              )
            : null,
  
        // ===== Navbar bawah: Beranda | Explore | Profil =====
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          indicatorColor: const Color(0xFFFCE4E8),
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: unhasMaroon),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.search),
              selectedIcon: Icon(Icons.search, color: unhasMaroon),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: unhasMaroon),
              label: 'Profil',
            ),
          ],
        ),
      );
    }
  }
  
  class _PostComposer extends StatelessWidget {
    const _PostComposer({required this.onTap});
  
    final VoidCallback onTap;
  
    @override
    Widget build(BuildContext context) {
      return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFEFF2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Color(0xFFB8B8C2),
                child: Icon(Icons.person, color: Colors.white),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Apa yang ingin kamu bagikan?',
                  style: TextStyle(fontSize: 15, color: Color(0xFF6B6B76)),
                ),
              ),
              Icon(Icons.image_outlined, size: 28),
            ],
          ),
        ),
      );
    }
  }
