import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/dummy_posts.dart';
import '../models/post.dart';

abstract class PostRepository {
  Stream<List<Post>> watchPosts();

  Future<void> createPost({
    required String authorId,
    required String authorName,
    required String faculty,
    required String major,
    required String content,
    required String category,
  });

  Future<void> toggleLike({required String postId, required String userId});
}

/// Dummy: data disimpan di memori. Hilang saat aplikasi di-restart.
class DummyPostRepository implements PostRepository {
  final List<Post> _posts = [...dummyPosts];
  final StreamController<List<Post>> _changes =
      StreamController<List<Post>>.broadcast();
  int _nextId = 1000;

  @override
  Stream<List<Post>> watchPosts() async* {
    yield List.unmodifiable(_posts);
    yield* _changes.stream;
  }

  @override
  Future<void> createPost({
    required String authorId,
    required String authorName,
    required String faculty,
    required String major,
    required String content,
    required String category,
  }) async {
    await Future.delayed(
      const Duration(milliseconds: 300),
    ); // simulasi jaringan
    _posts.insert(
      0,
      Post(
        id: 'p${_nextId++}',
        authorId: authorId,
        authorName: authorName,
        faculty: faculty,
        major: major,
        content: content,
        category: category,
        createdAt: DateTime.now(),
        likeCount: 0,
        commentCount: 0,
      ),
    );
    _changes.add(List.unmodifiable(_posts));
  }

  @override
  Future<void> toggleLike({
    required String postId,
    required String userId,
  }) async {
    final index = _posts.indexWhere((post) => post.id == postId);

    if (index == -1) {
      throw Exception('Postingan tidak ditemukan');
    }

    final post = _posts[index];
    final likedBy = [...post.likedBy];

    if (likedBy.contains(userId)) {
      likedBy.remove(userId);
    } else {
      likedBy.add(userId);
    }

    _posts[index] = Post(
      id: post.id,
      authorId: post.authorId,
      authorName: post.authorName,
      faculty: post.faculty,
      major: post.major,
      content: post.content,
      category: post.category,
      imageUrl: post.imageUrl,
      createdAt: post.createdAt,
      likeCount: likedBy.length,
      likedBy: likedBy,
      commentCount: post.commentCount,
    );

    _changes.add(List.unmodifiable(_posts));
  }
}

class FirestorePostRepository implements PostRepository {
  FirestorePostRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _firestore.collection('posts');

  @override
  Stream<List<Post>> watchPosts() {
    return _posts.orderBy('createdAt', descending: true).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        return Post.fromFirestore(doc.id, doc.data());
      }).toList();
    });
  }

  @override
  Future<void> createPost({
    required String authorId,
    required String authorName,
    required String faculty,
    required String major,
    required String content,
    required String category,
  }) async {
    await _posts.add({
      'authorId': authorId,
      'authorName': authorName,
      'faculty': faculty,
      'major': major,
      'content': content,
      'category': category,
      'imageUrl': '',
      'createdAt': FieldValue.serverTimestamp(),
      'likedBy': <String>[],
      'commentCount': 0,
    });
  }

  @override
  Future<void> toggleLike({
    required String postId,
    required String userId,
  }) async {
    final postRef = _posts.doc(postId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(postRef);

      if (!snapshot.exists) {
        throw Exception('Postingan tidak ditemukan');
      }

      final data = snapshot.data()!;
      final likedBy = (data['likedBy'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toSet();

      if (likedBy.contains(userId)) {
        transaction.update(postRef, {
          'likedBy': FieldValue.arrayRemove([userId]),
        });
      } else {
        transaction.update(postRef, {
          'likedBy': FieldValue.arrayUnion([userId]),
        });
      }
    });
  }
}
