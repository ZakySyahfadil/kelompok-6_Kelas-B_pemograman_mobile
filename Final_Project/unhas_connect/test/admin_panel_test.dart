
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:unhas_connect/models/post.dart';
import 'package:unhas_connect/models/user_model.dart';

import 'package:unhas_connect/repositories/post_repository.dart';
import 'package:unhas_connect/repositories/comment_repository.dart';

import 'package:unhas_connect/screens/admin/admin_dashboard_page.dart';
import 'package:unhas_connect/screens/admin/post_moderation_page.dart';
import 'package:unhas_connect/screens/admin/user_management_page.dart';
import 'package:unhas_connect/screens/home_page.dart';
import 'package:unhas_connect/screens/profile_screen.dart';

import 'package:unhas_connect/services/admin_service.dart';

/// Dummy loader untuk balasan profil selama widget testing.
Future<List<UserReply>> _emptyProfileReplies(
  String uid,
  List<Post> posts,
) async {
  return <UserReply>[];
}

class _FakeAdminService implements AdminService {
  _FakeAdminService({
    required List<UserModel> initialUsers,
    required List<Post> initialPosts,
  }) : _users = List<UserModel>.from(initialUsers),
       _posts = List<Post>.from(initialPosts);

  final List<UserModel> _users;
  final List<Post> _posts;

  final _usersController =
      StreamController<List<UserModel>>.broadcast();

  final _postsController =
      StreamController<List<Post>>.broadcast();

  void dispose() {
    _usersController.close();
    _postsController.close();
  }

  @override
  Stream<bool> watchIsAdmin(String uid) async* {
    final user = _users.where((u) => u.uid == uid).firstOrNull;

    yield user != null && user.isAdmin && !user.isSuspended;
  }

  @override
  Future<AdminDashboardSummary> getDashboardSummary() async {
    return AdminDashboardSummary(
      totalUsers: _users.length,
      totalPosts: _posts.length,
      suspendedUsers: _users.where((u) => u.isSuspended).length,
      recentPosts: _posts.take(5).toList(),
    );
  }

  @override
  Stream<List<UserModel>> watchAllUsers() async* {
    yield List<UserModel>.from(_users);
    yield* _usersController.stream;
  }

  @override
  Future<void> setUserSuspended({
    required String adminUid,
    required String targetUid,
    required bool suspended,
  }) async {
    final admin = _users.where((u) => u.uid == adminUid).firstOrNull;

    if (admin == null || !admin.isAdmin || admin.isSuspended) {
      throw const AdminAuthorizationException('Bukan admin');
    }

    final idx = _users.indexWhere((u) => u.uid == targetUid);

    if (idx == -1) {
      throw const AdminActionException('User tidak ditemukan');
    }

    final target = _users[idx];

    if (target.isAdmin) {
      throw const AdminActionException('Akun admin dilindungi');
    }

    _users[idx] = UserModel(
      uid: target.uid,
      name: target.name,
      email: target.email,
      role: target.role,
      faculty: target.faculty,
      major: target.major,
      isSuspended: suspended,
      createdAt: target.createdAt,
    );

    _usersController.add(List<UserModel>.from(_users));
  }

  @override
  Stream<List<Post>> watchAllPosts() async* {
    yield List<Post>.from(_posts);
    yield* _postsController.stream;
  }

  @override
  Future<void> deletePost({
    required String adminUid,
    required String postId,
  }) async {
    final admin = _users.where((u) => u.uid == adminUid).firstOrNull;

    if (admin == null || !admin.isAdmin || admin.isSuspended) {
      throw const AdminAuthorizationException('Bukan admin');
    }

    _posts.removeWhere((p) => p.id == postId);

    _postsController.add(List<Post>.from(_posts));
  }
}

void main() {
  final adminUser = UserModel(
    uid: 'admin-1',
    name: 'Admin Unhas',
    email: 'admin@unhas.ac.id',
    role: 'admin',
    createdAt: DateTime(2026, 1, 1),
  );

  final regularUser = UserModel(
    uid: 'user-1',
    name: 'Budi Mahasiswa',
    email: 'budi@student.unhas.ac.id',
    role: 'user',
    faculty: 'Fakultas Teknik',
    major: 'Informatika',
    createdAt: DateTime(2026, 1, 2),
  );

  final samplePosts = [
    Post(
      id: 'p1',
      authorId: 'user-1',
      authorName: 'Budi Mahasiswa',
      faculty: 'Fakultas Teknik',
      major: 'Informatika',
      content:
          'Info jadwal praktikum pemrograman mobile minggu ini.',
      category: 'Akademik',
      createdAt: DateTime.now().subtract(
        const Duration(hours: 1),
      ),
      likeCount: 5,
      commentCount: 2,
    ),
    Post(
      id: 'p2',
      authorId: 'admin-1',
      authorName: 'Admin Unhas',
      faculty: '',
      major: '',
      content: 'Selamat datang di UNHAS CONNECT!',
      category: 'Event',
      createdAt: DateTime.now().subtract(
        const Duration(hours: 3),
      ),
      likeCount: 10,
      commentCount: 0,
    ),
  ];

  group('Model parsing', () {
    test(
      'UserModel.fromFirestore parses optional fields',
      () {
        final user = UserModel.fromFirestore({
          'name': 'Siti',
          'email': 'siti@student.unhas.ac.id',
          'role': 'user',
          'fakultas': 'FMIPA',
          'prodi': 'Matematika',
          'isSuspended': true,
          'createdAt': Timestamp.fromDate(
            DateTime(2026, 5, 10),
          ),
        }, documentId: 'uid-99');

        expect(user.uid, 'uid-99');
        expect(user.faculty, 'FMIPA');
        expect(user.major, 'Matematika');
        expect(user.isSuspended, isTrue);
        expect(user.isAdmin, isFalse);
      },
    );

    test(
      'Post.fromFirestore provides safe defaults',
      () {
        final post = Post.fromFirestore('doc-1', {
          'authorName': 'Andi',
          'content': 'Halo kampus',
          'likeCount': 3,
        });

        expect(post.id, 'doc-1');
        expect(post.authorName, 'Andi');
        expect(post.category, 'Umum');
        expect(post.likeCount, 3);
        expect(post.commentCount, 0);
        expect(post.imageUrl, isNull);
      },
    );
  });

  group('HomePage Admin Button & Navigation', () {
    testWidgets(
      'Admin melihat tombol Admin Panel dan bisa ke Dashboard lalu kembali',
      (tester) async {
        final fakeService = _FakeAdminService(
          initialUsers: [adminUser, regularUser],
          initialPosts: samplePosts,
        );

        addTearDown(fakeService.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: HomePage(
              postRepository: DummyPostRepository(),
              commentRepository: DummyCommentRepository.instance,
              currentUser: adminUser,
              adminService: fakeService,
              currentUserId: adminUser.uid,
              profileUserStream: Stream.value(adminUser),
              profileRepliesLoader: _emptyProfileReplies,
            ),
          ),
        );

        await tester.pumpAndSettle();

        final adminButton =
            find.byIcon(Icons.verified_user_outlined);

        expect(adminButton, findsOneWidget);

        await tester.tap(adminButton);
        await tester.pumpAndSettle();

        expect(
          find.text('Admin Dashboard'),
          findsOneWidget,
        );

        expect(
          find.text('Admin Unhas'),
          findsNWidgets(2),
        );

        expect(
          find.text('Total Pengguna'),
          findsOneWidget,
        );

        expect(
          find.text('Total Postingan'),
          findsOneWidget,
        );

        expect(find.text('2'), findsNWidgets(2));

        await tester.tap(
          find.byTooltip('Kembali ke Beranda'),
        );

        await tester.pumpAndSettle();

        expect(find.text('UNHAS'), findsOneWidget);

        expect(
          find.text('Admin Dashboard'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'User biasa tidak melihat tombol Admin Panel di AppBar',
      (tester) async {
        final fakeService = _FakeAdminService(
          initialUsers: [adminUser, regularUser],
          initialPosts: samplePosts,
        );

        addTearDown(fakeService.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: HomePage(
              postRepository: DummyPostRepository(),
              commentRepository: DummyCommentRepository.instance,
              currentUser: regularUser,
              adminService: fakeService,
              currentUserId: regularUser.uid,
              profileUserStream: Stream.value(regularUser),
              profileRepliesLoader: _emptyProfileReplies,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.byIcon(Icons.verified_user_outlined),
          findsNothing,
        );
      },
    );

    testWidgets(
      'AdminAccessGuard menolak user biasa jika membuka AdminDashboardPage',
      (tester) async {
        final fakeService = _FakeAdminService(
          initialUsers: [adminUser, regularUser],
          initialPosts: samplePosts,
        );

        addTearDown(fakeService.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: AdminDashboardPage(
              currentUser: regularUser,
              adminService: fakeService,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Akses Ditolak'), findsOneWidget);
        expect(find.text('Total Pengguna'), findsNothing);
      },
    );
  });

  group('UserManagementPage', () {
    testWidgets(
      'Cari user, lindungi admin, dan tangguhkan user biasa',
      (tester) async {
        final fakeService = _FakeAdminService(
          initialUsers: [adminUser, regularUser],
          initialPosts: samplePosts,
        );

        addTearDown(fakeService.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: UserManagementPage(
              currentUser: adminUser,
              adminService: fakeService,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Admin Unhas'), findsOneWidget);
        expect(find.text('Budi Mahasiswa'), findsOneWidget);

        await tester.tap(find.text('Admin Unhas'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Akun admin dilindungi dan tidak dapat ditangguhkan.',
          ),
          findsOneWidget,
        );

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextField),
          'budi@',
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Budi Mahasiswa'),
          findsOneWidget,
        );

        expect(
          find.text('Admin Unhas'),
          findsNothing,
        );

        await tester.tap(find.text('Budi Mahasiswa'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tangguhkan Akun'));
        await tester.pumpAndSettle();

        expect(
          find.text('Tangguhkan akun?'),
          findsOneWidget,
        );

        await tester.tap(find.text('Tangguhkan'));
        await tester.pumpAndSettle();

        expect(find.text('Ditangguhkan'), findsOneWidget);
      },
    );
  });

  group('PostModerationPage', () {
    testWidgets(
      'Menampilkan postingan dan menghapus setelah konfirmasi',
      (tester) async {
        final fakeService = _FakeAdminService(
          initialUsers: [adminUser, regularUser],
          initialPosts: samplePosts,
        );

        addTearDown(fakeService.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: PostModerationPage(
              currentUser: adminUser,
              adminService: fakeService,
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            'Info jadwal praktikum pemrograman mobile minggu ini.',
          ),
          findsOneWidget,
        );

        expect(
          find.text('Selamat datang di UNHAS CONNECT!'),
          findsOneWidget,
        );

        await tester.tap(
          find.text('Hapus Postingan').first,
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Hapus postingan ini?'),
          findsOneWidget,
        );

        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Info jadwal praktikum pemrograman mobile minggu ini.',
          ),
          findsNothing,
        );

        expect(
          find.text('Selamat datang di UNHAS CONNECT!'),
          findsOneWidget,
        );
      },
    );
  });
}
