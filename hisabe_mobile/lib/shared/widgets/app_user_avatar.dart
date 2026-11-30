import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../features/settings/data/profile_repository.dart';

class AppUserAvatar extends ConsumerWidget {
  final double size;
  final bool border;
  final VoidCallback? onTap;

  const AppUserAvatar({
    super.key,
    this.size = 38,
    this.border = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final user = FirebaseAuth.instance.currentUser;
    final profileName = profileAsync.valueOrNull?.name;
    final fullName = (profileName != null && profileName.trim().isNotEmpty && profileName != 'User')
        ? profileName.trim()
        : (user?.displayName ?? user?.email?.split('@').first ?? 'User');
    final initial = fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U';
    final photoUrl = profileAsync.valueOrNull?.photoUrl ?? user?.photoURL;

    Widget imageWidget;
    final hasValidPhoto = photoUrl != null &&
        photoUrl.trim().isNotEmpty &&
        (photoUrl.startsWith('data:image') || photoUrl.startsWith('http'));

    if (hasValidPhoto) {
      if (photoUrl.startsWith('data:image')) {
        try {
          final bytes = base64Decode(photoUrl.split(',').last);
          imageWidget = Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildFallbackInitial(initial),
          );
        } catch (_) {
          imageWidget = _buildFallbackInitial(initial);
        }
      } else {
        imageWidget = Image.network(
          photoUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallbackInitial(initial),
        );
      }
    } else {
      imageWidget = _buildFallbackInitial(initial);
    }

    return GestureDetector(
      onTap: onTap ?? () => context.push('/settings/profile'),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF0F3E28),
          border: border
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1.0,
                )
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: imageWidget,
      ),
    );
  }

  Widget _buildFallbackInitial(String initial) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D5C3A), Color(0xFF10B981)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: size * 0.44,
          ),
        ),
      ),
    );
  }
}
