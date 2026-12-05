import 'package:flutter/material.dart';
import '../models/student_model.dart';

class StatusBadge extends StatelessWidget {
  final StudentStatus status;
  final bool isCompact;

  const StatusBadge({
    super.key,
    required this.status,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    IconData icon;

    switch (status) {
      case StudentStatus.en_cours:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        icon = Icons.play_circle_filled_rounded;
        break;
      case StudentStatus.suspendu:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        icon = Icons.pause_circle_filled_rounded;
        break;
      case StudentStatus.diplome:
        bg = const Color(0xFFEEF2FF);
        fg = const Color(0xFF4338CA);
        icon = Icons.school_rounded;
        break;
    }

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: fg.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
            Text(
              status.label,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class StudentTypeBadge extends StatelessWidget {
  final StudentType studentType;

  const StudentTypeBadge({super.key, required this.studentType});

  @override
  Widget build(BuildContext context) {
    final isAlt = studentType == StudentType.alternant;
    final bg = isAlt ? const Color(0xFFE0F2FE) : const Color(0xFFF1F5F9);
    final fg = isAlt ? const Color(0xFF0369A1) : const Color(0xFF475569);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAlt ? Icons.work_outline_rounded : Icons.menu_book_rounded,
            size: 11,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            studentType.label,
            style: TextStyle(
              color: fg,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
