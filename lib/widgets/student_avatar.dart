import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/api_config.dart';
import '../theme/app_theme.dart';

class StudentAvatar extends StatelessWidget {
  final Student student;
  final double radius;
  final double fontSize;
  final Color? backgroundColor;
  final Color? textColor;

  const StudentAvatar({
    super.key,
    required this.student,
    this.radius = 26,
    this.fontSize = 16,
    this.backgroundColor,
    this.textColor,
  });

  ImageProvider? _resolveImage() {
    if (student.avatarBytes != null) {
      return MemoryImage(student.avatarBytes!);
    }
    if (student.avatarFileId != null && student.avatarFileId!.isNotEmpty) {
      return NetworkImage('${ApiConfig.baseUrl}/files/${student.avatarFileId}');
    }
    if (student.avatarUrl != null && student.avatarUrl!.isNotEmpty) {
      return NetworkImage(student.avatarUrl!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final img = _resolveImage();
    final bg = backgroundColor ?? AppTheme.secondaryCyan.withOpacity(0.15);
    final fg = textColor ?? (isDark ? AppTheme.secondaryCyan : AppTheme.primaryBlue);

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      backgroundImage: img,
      child: img == null
          ? Text(
              student.initials,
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
