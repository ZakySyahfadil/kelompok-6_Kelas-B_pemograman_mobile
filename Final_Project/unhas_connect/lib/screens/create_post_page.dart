
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../repositories/post_repository.dart';
import '../theme/app_colors.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({
    super.key,
    required this.postRepository,
    this.currentUser,
  });

  final PostRepository postRepository;
  final UserModel? currentUser;

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();

  static const List<String> _categories = [
    'Akademik',
    'Event',
    'Organisasi',
    'Jual Beli',
    'Lost & Found',
  ];

  String? _selectedCategory;
  String? _categoryError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final isFormValid = _formKey.currentState?.validate() ?? false;
    final isCategoryValid = _selectedCategory != null;

    if (!isCategoryValid) {
      setState(() {
        _categoryError = 'Pilih kategori postingan';
      });
    }

    if (!isFormValid || !isCategoryValid) return;

    final user = widget.currentUser;

    String authorId;
    String authorName;
    String faculty;
    String major;

    if (user == null) {
      if (widget.postRepository is! DummyPostRepository) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Data pengguna tidak ditemukan. Silakan login ulang.',
              ),
            ),
          );
        return;
      }

      // Data sementara untuk preview mode.
      authorId = 'preview-user';
      authorName = 'Pengguna';
      faculty = '';
      major = '';
    } else {
      authorId = user.uid;

      final rawName = user.name.trim();
      authorName = rawName.isEmpty ? 'Pengguna' : rawName;

      faculty = (user.faculty ?? '').trim();
      major = (user.major ?? '').trim();
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
    });

    try {
      await widget.postRepository.createPost(
        authorId: authorId,
        authorName: authorName,
        faculty: faculty,
        major: major,
        content: _contentController.text.trim(),
        category: _selectedCategory!,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      final message = e.code == 'permission-denied'
          ? 'Kamu tidak memiliki izin untuk membuat postingan.'
          : 'Gagal menyimpan postingan. Silakan coba lagi.';

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message)),
        );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Terjadi kesalahan. Periksa koneksi internet dan coba lagi.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.currentUser;

    final rawName = user?.name.trim() ?? '';
    final authorName = rawName.isEmpty ? 'Pengguna' : rawName;

    final faculty = (user?.faculty ?? '').trim();
    final major = (user?.major ?? '').trim();

    final academicText = [
      if (faculty.isNotEmpty) faculty,
      if (major.isNotEmpty) major,
    ].join(' • ');

    final avatarLetter = authorName[0].toUpperCase();

    return Scaffold(
      backgroundColor: unhasBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Buat Postingan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE6E6EA),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: const Color(0xFFFCE4E8),
                        child: Text(
                          avatarLetter,
                          style: const TextStyle(
                            color: unhasMaroon,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              authorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            if (academicText.isNotEmpty)
                              Text(
                                academicText,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Apa yang ingin kamu bagikan?',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contentController,
                  enabled: !_isSubmitting,
                  minLines: 5,
                  maxLines: 10,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Tulis sesuatu untuk mahasiswa Unhas...',
                    filled: true,
                    fillColor: Colors.white,
                    alignLabelWithHint: true,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Color(0xFFE6E6EA),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Color(0xFFE6E6EA),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: unhasMaroon,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Colors.redAccent,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Colors.redAccent,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Isi postingan tidak boleh kosong';
                    }

                    if (value.trim().length > 500) {
                      return 'Maksimal 500 karakter';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 24),
                const Text(
                  'Kategori Postingan',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((category) {
                    final isSelected = _selectedCategory == category;

                    return ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      selectedColor: unhasMaroon,
                      backgroundColor: const Color(0xFFEFEFF2),
                      showCheckmark: false,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                      onSelected: _isSubmitting
                          ? null
                          : (selected) {
                              setState(() {
                                _selectedCategory =
                                    selected ? category : null;
                                _categoryError = null;
                              });
                            },
                    );
                  }).toList(),
                ),
                if (_categoryError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _categoryError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: unhasMaroon,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          unhasMaroon.withValues(alpha: 0.6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Posting',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
