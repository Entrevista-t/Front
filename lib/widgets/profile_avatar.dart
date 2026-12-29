import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';

/// The profile photo, or a decorative initial when a photo is unavailable.
class ProfileAvatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final bool demo;

  /// Beside the tabs on a phone on its side.
  final bool small;

  const ProfileAvatar({super.key, required this.name, this.photoUrl, required this.demo, this.small = false});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = small ? 52.0 : (context.isPhone ? 64.0 : 76.0);
    final initial = Text(
      name.trim().characters.firstOrNull ?? '',
      style: appText(34, 400, serif: true, height: 1, color: c.accent),
    );
    final path = photoUrl;

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.tint,
          border: Border.all(color: c.accent.withValues(alpha: .32)),
        ),
        child: demo || path == null || path.isEmpty
            ? initial
            : Image(
                image: NetworkImage('${ApiService.baseUrl}$path'),
                width: size,
                height: size,
                fit: BoxFit.cover,
                frameBuilder: (_, child, frame, loaded) =>
                    loaded || frame != null ? child : initial,
                errorBuilder: (_, __, ___) => initial,
              ),
      ),
    );
  }
}
