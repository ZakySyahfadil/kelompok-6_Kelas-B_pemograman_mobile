import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/dummy_comments.dart';
import '../models/comment.dart';

abstract class CommentRepository {
  Stream<List<Comment>> watchComments(String postId);

  Future<void> addComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String content,
  });

  Future<void> deleteComment(String postId, String commentId);
}

/// Dummy repository untuk preview dan testing.
class DummyCommentRepository implements CommentRepository {
  DummyCommentRepository._();

  static final DummyCommentRepository instance = DummyCommentRepository._();

  final Map<String, List<Comment>> _store = buildDummyComments();
  final StreamController<String> _changes =
      StreamController<String>.broadcast();

  int _nextId = 1000;

  List<Comment> _snapshot(String postId) {
    final list = [...(_store[postId] ?? <Comment>[])];
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Stream<List<Comment>> watchComments(String postId) async* {
    yield _snapshot(postId);
    yield* _changes.stream.where((id) => id == postId).map(_snapshot);
  }

  @override
  Future<void> addComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String content,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    _store
        .putIfAbsent(postId, () => [])
        .add(
          Comment(
            id: 'c${_nextId++}',
            authorId: authorId,
            authorName: authorName,
            content: content,
            createdAt: DateTime.now(),
          ),
        );

    _changes.add(postId);
  }

  @override
  Future<void> deleteComment(String postId, String commentId) async {
    _store[postId]?.removeWhere((c) => c.id == commentId);
    _changes.add(postId);
  }
}

/// Firestore repository untuk aplikasi utama.
class FirestoreCommentRepository implements CommentRepository {
  FirestoreCommentRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _comments(String postId) {
    return _firestore.collection('posts').doc(postId).collection('comments');
  }

  @override
  Stream<List<Comment>> watchComments(String postId) {
    return _comments(postId).orderBy('createdAt').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Comment.fromFirestore(doc.id, doc.data()))
          .toList();
    });
  }

  @override
  Future<void> addComment({
    required String postId,
    required String authorId,
    required String authorName,
    required String content,
  }) async {
    final postRef = _firestore.collection('posts').doc(postId);
    final commentRef = _comments(postId).doc();

    await _firestore.runTransaction((transaction) async {
      final postSnapshot = await transaction.get(postRef);

      if (!postSnapshot.exists) {
        throw Exception('Postingan tidak ditemukan');
      }

      transaction.set(commentRef, {
        'authorId': authorId,
        'authorName': authorName,
        'content': content,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(postRef, {'commentCount': FieldValue.increment(1)});
    });
  }

  @override
  Future<void> deleteComment(String postId, String commentId) async {
    final postRef = _firestore.collection('posts').doc(postId);
    final commentRef = _comments(postId).doc(commentId);

    await _firestore.runTransaction((transaction) async {
      final commentSnapshot = await transaction.get(commentRef);

      if (!commentSnapshot.exists) return;

      transaction.delete(commentRef);
      transaction.update(postRef, {'commentCount': FieldValue.increment(-1)});
    });
  }
}
