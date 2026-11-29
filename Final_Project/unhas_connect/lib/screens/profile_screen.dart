import 'dart:convert';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/user_service.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  final String uid;

  const ProfileScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: UserService().watchUser(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (snapshot.hasError || user == null) {
          return const Scaffold(
            body: Center(child: Text('Gagal memuat profil.')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Profil Saya'),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Edit Profil',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(user: user),
                    ),
                  );
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(child: ProfileAvatar(photoBase64: user.photoBase64)),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Center(child: Text(user.email)),
              const SizedBox(height: 24),
              _InfoTile(
                icon: Icons.account_balance,
                label: 'Fakultas',
                value: user.faculty ?? '',
              ),
              _InfoTile(
                icon: Icons.school,
                label: 'Program Studi',
                value: user.major ?? '',
              ),
              _InfoTile(
                icon: Icons.info_outline,
                label: 'Bio',
                value: user.bio,
              ),
            ],
          ),
        );
      },
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  final String photoBase64;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.photoBase64,
    this.radius = 56,
  });

  @override
  Widget build(BuildContext context) {
    ImageProvider? image;
    if (photoBase64.isNotEmpty) {
      try {
        image = MemoryImage(base64Decode(photoBase64));
      } catch (_) {
        image = null;
      }
    }

    return CircleAvatar(
      radius: radius,
      backgroundImage: image,
      child: image == null ? Icon(Icons.person, size: radius) : null,
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value.isEmpty ? '-' : value),
    );
  }
}
