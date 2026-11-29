import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post.dart';
import '../models/user_model.dart';
import 'user_service.dart';

class AdminDashboardSummary {
  const AdminDashboardSummary({
    required this.totalUsers,
    required this.totalPosts,
    required this.suspendedUsers,
    required this.recentPosts,
  });

  final int totalUsers;
  final int totalPosts;
  final int suspendedUsers;
  final List<Post> recentPosts;
}

class AdminAuthorizationException implements Exception {
  const AdminAuthorizationException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AdminActionException implements Exception {
  const AdminActionException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class AdminService {
  Stream<bool> watchIsAdmin(String uid);
  Future<AdminDashboardSummary> getDashboardSummary();
  Stream<List<UserModel>> watchAllUsers();
  Future<void> setUserSuspended({
    required String adminUid,
    required String targetUid,
    required bool suspended,
  });
  Stream<List<Post>> watchAllPosts();
  Future<void> deletePost({
    required String adminUid,
    required String postId,
  });
}

class FirestoreAdminService implements AdminService {
  FirestoreAdminService({
    FirebaseFirestore? firestore,
    UserService? userService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _userService = userService ?? UserService();

  final FirebaseFirestore _firestore;
  final UserService _userService;

  Future<void> _requireAdmin(String adminUid) async {
    final admin = await _userService.getUser(adminUid);
    if (admin == null || !admin.isAdmin || admin.isSuspended) {
      throw const AdminAuthorizationException(
        'Akses ditolak: hanya admin aktif yang diizinkan melakukan aksi ini.',
      );
    }
  }

  @override
  Stream<bool> watchIsAdmin(String uid) {
    return _userService.watchUser(uid).map(
          (user) => user != null && user.isAdmin && !user.isSuspended,
        );
  }

  @override
  Future<AdminDashboardSummary> getDashboardSummary() async {
    final usersCountFuture = _firestore.collection('users').count().get();
    final postsCountFuture = _firestore.collection('posts').count().get();
    final suspendedCountFuture = _firestore
        .collection('users')
        .where('isSuspended', isEqualTo: true)
        .count()
        .get();
    final recentPostsFuture = _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .limit(5)
        .get();

    final results = await Future.wait<dynamic>([
      usersCountFuture,
      postsCountFuture,
      suspendedCountFuture,
      recentPostsFuture,
    ]);

    final usersCount = (results[0] as AggregateQuerySnapshot).count ?? 0;
    final postsCount = (results[1] as AggregateQuerySnapshot).count ?? 0;
    final suspendedCount = (results[2] as AggregateQuerySnapshot).count ?? 0;
    final recentSnapshot =
        results[3] as QuerySnapshot<Map<String, dynamic>>;

    final recentPosts = recentSnapshot.docs
        .map((doc) => Post.fromFirestore(doc.id, doc.data()))
        .toList();

    return AdminDashboardSummary(
      totalUsers: usersCount,
      totalPosts: postsCount,
      suspendedUsers: suspendedCount,
      recentPosts: recentPosts,
    );
  }

  @override
  Stream<List<UserModel>> watchAllUsers() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      final users = snapshot.docs
          .map(
            (doc) => UserModel.fromFirestore(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();
      users.sort((a, b) {
        final aKey = (a.name.isNotEmpty ? a.name : a.email).toLowerCase();
        final bKey = (b.name.isNotEmpty ? b.name : b.email).toLowerCase();
        return aKey.compareTo(bKey);
      });
      return users;
    });
  }

  @override
  Future<void> setUserSuspended({
    required String adminUid,
    required String targetUid,
    required bool suspended,
  }) async {
    await _requireAdmin(adminUid);

    if (targetUid == adminUid) {
      throw const AdminActionException(
        'Tidak dapat mengubah status akun admin yang sedang login.',
      );
    }

    final targetRef = _firestore.collection('users').doc(targetUid);
    final targetSnap = await targetRef.get();
    if (!targetSnap.exists || targetSnap.data() == null) {
      throw const AdminActionException('Akun pengguna tidak ditemukan.');
    }

    final targetUser = UserModel.fromFirestore(
      targetSnap.data()!,
      documentId: targetSnap.id,
    );
    if (targetUser.isAdmin) {
      throw const AdminActionException(
        'Akun admin dilindungi dan tidak dapat ditangguhkan.',
      );
    }

    await targetRef.update({'isSuspended': suspended});
  }

  @override
  Stream<List<Post>> watchAllPosts() {
    return _firestore.collection('posts').snapshots().map((snapshot) {
      final posts = snapshot.docs
          .map((doc) => Post.fromFirestore(doc.id, doc.data()))
          .toList();
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return posts;
    });
  }

  @override
  Future<void> deletePost({
    required String adminUid,
    required String postId,
  }) async {
    await _requireAdmin(adminUid);

    final postRef = _firestore.collection('posts').doc(postId);
    final postSnap = await postRef.get();
    if (!postSnap.exists) {
      throw const AdminActionException(
        'Postingan tidak ditemukan atau sudah dihapus.',
      );
    }

    // shortcut: firebase_storage belum ada di pubspec.yaml; hapus file Storage di sini jika nanti diaktifkan.
    // Bersihkan subkoleksi comments agar tidak meninggalkan dokumen yatim.
    final commentsSnap = await postRef.collection('comments').get();
    final commentDocs = commentsSnap.docs;
    for (var i = 0; i < commentDocs.length; i += 450) {
      final batch = _firestore.batch();
      final end = (i + 450 < commentDocs.length) ? i + 450 : commentDocs.length;
      for (var j = i; j < end; j++) {
        batch.delete(commentDocs[j].reference);
      }
      await batch.commit();
    }

    await postRef.delete();
  }
}
