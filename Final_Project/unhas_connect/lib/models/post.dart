import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String? authorId;
  final String authorName;
  final String faculty;
  final String major;
  final String content;
  final String category;
  final String? imageUrl;
  final DateTime createdAt;
  final int likeCount;
  final List<String> likedBy;
  final int commentCount;

  const Post({
    required this.id,
    this.authorId,
    required this.authorName,
    required this.faculty,
    required this.major,
    required this.content,
    required this.category,
    this.imageUrl,
    required this.createdAt,
    required this.likeCount,
    this.likedBy = const [],
    required this.commentCount,
  });

  factory Post.fromFirestore(String id, Map<String, dynamic> data) {
    final rawCreatedAt = data['createdAt'];
    DateTime createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    final rawImageUrl = data['imageUrl'] as String?;

    final rawLikedBy = data['likedBy'];
    final likedBy = rawLikedBy is List
        ? rawLikedBy.whereType<String>().toList()
        : const <String>[];

    return Post(
      id: id,
      authorId: (data['authorId'] ?? data['uid']) as String?,
      authorName: (data['authorName'] ?? data['author'] ?? 'Pengguna') as String,
      faculty: (data['faculty'] ?? '') as String,
      major: (data['major'] ?? '') as String,
      content: (data['content'] ?? '') as String,
      category: (data['category'] ?? 'Umum') as String,
      imageUrl: rawImageUrl != null && rawImageUrl.trim().isNotEmpty
          ? rawImageUrl.trim()
          : null,
      createdAt: createdAt,
      // Kalau dokumen punya likedBy, jumlah like = panjang daftarnya.
      // Kalau tidak (data lama), pakai field likeCount.
      likeCount: rawLikedBy is List
          ? likedBy.length
          : (data['likeCount'] as num?)?.toInt() ?? 0,
      likedBy: likedBy,
      commentCount: (data['commentCount'] as num?)?.toInt() ?? 0,
    );
  }
}