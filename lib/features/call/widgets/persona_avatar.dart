import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/models/app_models.dart';

/// Goodmorning 아바타 — 음성 성별 기반
class PersonaAvatar extends StatelessWidget {
  final VoiceGender gender;
  final double size;

  const PersonaAvatar({
    super.key,
    required this.gender,
    this.size = 100,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF1C1C1E),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          gender == VoiceGender.female
              ? CupertinoIcons.person_crop_circle
              : CupertinoIcons.person_crop_circle_fill,
          size: size * 0.45,
          color: Colors.white,
        ),
      ),
    );
  }
}
