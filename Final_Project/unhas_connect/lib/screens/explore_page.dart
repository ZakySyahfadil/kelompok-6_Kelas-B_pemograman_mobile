import 'package:flutter/material.dart';

import '../repositories/post_repository.dart';
import '../models/post.dart';
import '../theme/app_colors.dart';
import '../widgets/post_card.dart';

enum _SearchFilter { top, recent }

class ExplorePage extends StatefulWidget {
  const ExplorePage({
    super.key,
    required this.posts,
    required this.repository,
    required this.currentUserId,
    this.onCommentTap,
  });

  final List<Post> posts;
  final PostRepository repository;
  final String currentUserId;
  final void Function(Post post)? onCommentTap;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  static const _suggestedTopics = [
    'Akademik',
    'Event',
    'Organisasi',
    'Jual Beli',
    'Lost & Found',
  ];

  final _searchController = TextEditingController();
  String _submittedQuery = '';
  bool _hasText = false;
  _SearchFilter _filter = _SearchFilter.top;

  List<Post> get _sourcePosts => widget.posts;

  List<Post> get _suggestedAccounts {
    final seen = <String>{};
    final accounts = <Post>[];
    final sorted = [..._sourcePosts]
      ..sort(
        (a, b) => (b.likeCount + b.commentCount).compareTo(
          a.likeCount + a.commentCount,
        ),
      );
    for (final post in sorted) {
      if (seen.add(post.authorName)) {
        accounts.add(post);
      }
    }
    return accounts;
  }

  List<Post> get _searchResults {
    final q = _submittedQuery.toLowerCase();
    final results = _sourcePosts.where((post) {
      return post.content.toLowerCase().contains(q) ||
          post.authorName.toLowerCase().contains(q) ||
          post.faculty.toLowerCase().contains(q) ||
          post.major.toLowerCase().contains(q) ||
          post.category.toLowerCase().contains(q);
    }).toList();

    if (_filter == _SearchFilter.top) {
      results.sort(
        (a, b) => (b.likeCount + b.commentCount).compareTo(
          a.likeCount + a.commentCount,
        ),
      );
    } else {
      results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return results;
  }

  void _applySearch(String text) {
    FocusScope.of(context).unfocus();
    _searchController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {
      _hasText = text.isNotEmpty;
      _submittedQuery = text.trim();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _hasText = false;
      _submittedQuery = '';
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = _submittedQuery.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) {
              final hasText = value.isNotEmpty;
              if (value.trim().isEmpty && _submittedQuery.isNotEmpty) {
                setState(() {
                  _hasText = hasText;
                  _submittedQuery = '';
                });
              } else if (hasText != _hasText) {
                setState(() => _hasText = hasText);
              }
            },
            onSubmitted: (value) {
              setState(() => _submittedQuery = value.trim());
            },
            decoration: InputDecoration(
              hintText: 'Cari topik, postingan, atau akun...',
              hintStyle: const TextStyle(
                color: Color(0xFF9A97A2),
                fontSize: 14,
              ),
              prefixIcon: const Icon(Icons.search, color: unhasMaroon),
              suffixIcon: _hasText
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _clearSearch,
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE6E6EA)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE6E6EA)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: unhasMaroon, width: 1.5),
              ),
            ),
          ),
        ),
        if (!isSearching)
          Expanded(child: _buildSuggestions())
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _FilterTabButton(
                    label: 'Top Post',
                    selected: _filter == _SearchFilter.top,
                    onTap: () => setState(() => _filter = _SearchFilter.top),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterTabButton(
                    label: 'Recent Post',
                    selected: _filter == _SearchFilter.recent,
                    onTap: () => setState(() => _filter = _SearchFilter.recent),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildResults()),
        ],
      ],
    );
  }

  Widget _buildSuggestions() {
    final accounts = _suggestedAccounts;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Text(
          'Topik yang Disarankan',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF25232B),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestedTopics.map((topic) {
            return ActionChip(
              avatar: const Icon(Icons.tag, size: 16, color: unhasMaroon),
              label: Text(topic),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFE6E6EA)),
              shape: const StadiumBorder(),
              labelStyle: const TextStyle(
                color: Color(0xFF25232B),
                fontWeight: FontWeight.w500,
              ),
              onPressed: () => _applySearch(topic),
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        const Text(
          'Akun yang Disarankan',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF25232B),
          ),
        ),
        const SizedBox(height: 10),
        ...accounts.map((account) {
          final initial = account.authorName.isNotEmpty
              ? account.authorName[0].toUpperCase()
              : '?';
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _applySearch(account.authorName),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE6E6EA)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(0xFFFCE4E8),
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: unhasMaroon,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.authorName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF25232B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${account.faculty} • ${account.major}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B6B76),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF9A97A2),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildResults() {
    final results = _searchResults;

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 48,
                color: Color(0xFF9A97A2),
              ),
              const SizedBox(height: 10),
              const Text(
                'Tidak ada postingan yang cocok',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              const Text(
                'Coba ubah kata kunci pencarianmu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF6B6B76)),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _clearSearch,
                child: const Text(
                  'Reset pencarian',
                  style: TextStyle(color: unhasMaroon),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: results.length,
      itemBuilder: (context, i) {
        final post = results[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PostCard(
            key: ValueKey('explore_${post.id}'),
            post: post,
            repository: widget.repository,
            currentUserId: widget.currentUserId,
            onCommentTap: widget.onCommentTap != null
                ? () => widget.onCommentTap!(post)
                : null,
          ),
        );
      },
    );
  }
}

class _FilterTabButton extends StatelessWidget {
  const _FilterTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? unhasMaroon : const Color(0xFFEFEFF2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF25232B),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
