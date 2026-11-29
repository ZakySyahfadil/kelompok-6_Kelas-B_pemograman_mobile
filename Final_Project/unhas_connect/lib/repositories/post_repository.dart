import '../data/dummy_posts.dart';
import '../models/post.dart';

abstract class PostRepository {
  Stream<List<Post>> watchPosts();
}

/// Dummy: data dari dummy_posts.dart.
class DummyPostRepository implements PostRepository {
  @override
  Stream<List<Post>> watchPosts() => Stream.value(dummyPosts);
}