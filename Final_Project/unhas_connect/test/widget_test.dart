import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:unhas_connect/repositories/post_repository.dart';
import 'package:unhas_connect/screens/create_post_page.dart';

void main() {
  testWidgets('CreatePostPage menampilkan form pembuatan postingan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: CreatePostPage(postRepository: DummyPostRepository())),
    );

    expect(find.text('Buat Postingan'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
  });
}
