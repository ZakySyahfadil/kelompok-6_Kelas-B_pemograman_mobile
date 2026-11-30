import 'dart:convert';
import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/user_service.dart';
import '../theme/app_colors.dart';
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
            body: Center(
              child: CircularProgressIndicator(color: unhasMaroon),
            ),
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
            title: const Text(
              'Profil Saya',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: unhasMaroon),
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
              const SizedBox(width: 4),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ProfileHeader(user: user),
              const SizedBox(height: 16),
              _InfoCard(
                children: [
                  _InfoRow(
                    icon: Icons.account_balance_outlined,
                    label: 'Fakultas',
                    value: user.faculty ?? '',
                  ),
                  const Divider(height: 24),
                  _InfoRow(
                    icon: Icons.school_outlined,
                    label: 'Program Studi',
                    value: user.major ?? '',
                  ),
                  const Divider(height: 24),
                  _InfoRow(
                    icon: Icons.info_outline,
                    label: 'Bio',
                    value: user.bio,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final UserModel user;

  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          ProfileAvatar(photoBase64: user.photoBase64),
          const SizedBox(height: 16),
          Text(
            user.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2B1B3D),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user.email,
            style: const TextStyle(color: Color(0xFF6B6B76)),
          ),
        ],
      ),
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

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: unhasMaroon,
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFFCE4E8),
        backgroundImage: image,
        child: image == null
            ? Icon(Icons.person, size: radius, color: unhasMaroon)
            : null,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: const Color(0xFFFCE4E8),
          child: Icon(icon, size: 20, color: unhasMaroon),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B6B76),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value.isEmpty ? '-' : value,
                style: const TextStyle(fontSize: 15),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
