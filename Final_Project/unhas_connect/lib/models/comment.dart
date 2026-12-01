import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  final String id;
  final String authorId;
  final String authorName;
  final String content;
  final DateTime createdAt;

  const Comment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.content,
    required this.createdAt,
  });

  factory Comment.fromFirestore(String id, Map<String, dynamic> data) {
    final rawCreatedAt = data['createdAt'];

    DateTime createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    } else {
      createdAt = DateTime.now();
    }

    return Comment(
      id: id,
      authorId: (data['authorId'] ?? '') as String,
      authorName: (data['authorName'] ?? 'Pengguna') as String,
      content: (data['content'] ?? '') as String,
      createdAt: createdAt,
    );
  }
}
