import 'package:flutter/material.dart';
import '../models/teacher_model.dart';

class TeacherStatusBadge extends StatelessWidget {
  final TeacherStatus status;
  final bool isCompact;

  const TeacherStatusBadge({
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
      case TeacherStatus.actif:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        icon = Icons.check_circle_rounded;
        break;
      case TeacherStatus.en_conge:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        icon = Icons.beach_access_rounded;
        break;
      case TeacherStatus.inactif:
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        icon = Icons.cancel_rounded;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 12,
        vertical: isCompact ? 3 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isCompact ? 12 : 16, color: fg),
          SizedBox(width: isCompact ? 4 : 6),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: isCompact ? 11 : 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class TeacherContractBadge extends StatelessWidget {
  final TeacherContractType contractType;

  const TeacherContractBadge({super.key, required this.contractType});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    IconData icon;

    switch (contractType) {
      case TeacherContractType.permanent:
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0369A1);
        icon = Icons.verified_user_outlined;
        break;
      case TeacherContractType.vacataire:
        bg = const Color(0xFFF3E8FF);
        fg = const Color(0xFF7E22CE);
        icon = Icons.schedule_rounded;
        break;
      case TeacherContractType.contractuel:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
        icon = Icons.description_outlined;
        break;
    }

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
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 4),
          Text(
            contractType.label,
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

class ConflictSeverityBadge extends StatelessWidget {
  final ConflictSeverity severity;

  const ConflictSeverityBadge({super.key, required this.severity});

  @override
  Widget build(BuildContext context) {
    final isCritical = severity == ConflictSeverity.critique;
    final bg = isCritical ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7);
    final fg = isCritical ? const Color(0xFFB91C1C) : const Color(0xFFB45309);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withOpacity(0.3)),
      ),
      child: Text(
        isCritical ? 'Critique' : 'Alerte',
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
