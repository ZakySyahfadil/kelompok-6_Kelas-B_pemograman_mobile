import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../services/user_service.dart';
import '../theme/app_colors.dart';
import 'profile_screen.dart' show ProfileAvatar;

class EditProfileScreen extends StatefulWidget {
  final UserModel user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameC;
  late final TextEditingController _facultyC;
  late final TextEditingController _majorC;
  late final TextEditingController _bioC;

  String _photoBase64 = '';
  bool _photoChanged = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameC = TextEditingController(text: widget.user.name);
    _facultyC = TextEditingController(text: widget.user.faculty ?? '');
    _majorC = TextEditingController(text: widget.user.major ?? '');
    _bioC = TextEditingController(text: widget.user.bio);
    _photoBase64 = widget.user.photoBase64;
  }

  @override
  void dispose() {
    _nameC.dispose();
    _facultyC.dispose();
    _majorC.dispose();
    _bioC.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      floatingLabelStyle: const TextStyle(color: unhasMaroon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: unhasMaroon, width: 2),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 70,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    setState(() {
      _photoBase64 = base64Encode(bytes);
      _photoChanged = true;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await UserService().updateProfile(
        uid: widget.user.uid,
        name: _nameC.text.trim(),
        faculty: _facultyC.text.trim(),
        major: _majorC.text.trim(),
        bio: _bioC.text.trim(),
        photoBase64: _photoChanged ? _photoBase64 : null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Edit Profil',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Stack(
                children: [
                  ProfileAvatar(photoBase64: _photoBase64),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: unhasMaroon,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                        tooltip: 'Ganti foto',
                        onPressed: _saving ? null : _pickPhoto,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _nameC,
              cursorColor: unhasMaroon,
              decoration: _decoration('Nama'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _facultyC,
              cursorColor: unhasMaroon,
              decoration: _decoration('Fakultas'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _majorC,
              cursorColor: unhasMaroon,
              decoration: _decoration('Program Studi'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _bioC,
              cursorColor: unhasMaroon,
              maxLines: 4,
              maxLength: 150,
              decoration: _decoration('Bio'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: unhasMaroon,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
