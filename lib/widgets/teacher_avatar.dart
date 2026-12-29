import 'package:flutter/material.dart';
import '../models/teacher_model.dart';
import '../services/api_config.dart';
import '../theme/app_theme.dart';

class TeacherAvatar extends StatelessWidget {
  final Teacher teacher;
  final double radius;
  final double fontSize;
  final Color? backgroundColor;
  final Color? textColor;

  const TeacherAvatar({
    super.key,
    required this.teacher,
    this.radius = 26,
    this.fontSize = 16,
    this.backgroundColor,
    this.textColor,
  });

  ImageProvider? _resolveImage() {
    if (teacher.avatarBytes != null) {
      return MemoryImage(teacher.avatarBytes!);
    }
    if (teacher.avatarFileId != null && teacher.avatarFileId!.isNotEmpty) {
      return NetworkImage('${ApiConfig.baseUrl}/files/${teacher.avatarFileId}');
    }
    if (teacher.avatarUrl != null && teacher.avatarUrl!.isNotEmpty) {
      return NetworkImage(teacher.avatarUrl!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final img = _resolveImage();
    final bg = backgroundColor ?? AppTheme.accentIndigo.withOpacity(0.14);
    final fg =
        textColor ?? (isDark ? const Color(0xFF818CF8) : AppTheme.accentIndigo);

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      backgroundImage: img,
      child: img == null
          ? Text(
              teacher.initials,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.bold,
                fontSize: fontSize,
              ),
            )
          : null,
    );
  }
}
