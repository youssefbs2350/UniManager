import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../services/user_session_controller.dart';
import '../../theme/app_theme.dart';
import 'session_form_screen.dart';

class SessionDetailSheet extends StatelessWidget {
  final ScheduleSessionModel session;

  const SessionDetailSheet({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final repo = CourseScheduleRepository();
    final subject = repo.getSubjectById(session.matiereId);
    final room = repo.getRoomById(session.salleId);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final dateStr =
        '${session.date.day.toString().padLeft(2, '0')}/${session.date.month.toString().padLeft(2, '0')}/${session.date.year}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: subtitleColor.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: session.typeSeance.color.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      session.typeSeance.label,
                      style: TextStyle(
                        color: session.typeSeance.color,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: session.statut.color.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      session.statut.label,
                      style: TextStyle(
                        color: session.statut.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                session.matiereLibelle.isNotEmpty
                    ? session.matiereLibelle
                    : session.matiereId,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              if (session.matiereCode.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Code ${session.matiereCode}${subject != null ? " • Coeff. ${subject.coefficient} • ${subject.volumeHoraire.toStringAsFixed(0)}h" : ""}',
                    style: TextStyle(
                        fontSize: 13,
                        color: subtitleColor,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 16),
              _detailRow(Icons.person_outline, 'Enseignant',
                  session.enseignantNom, subtitleColor),
              _detailRow(
                  Icons.meeting_room_outlined,
                  'Salle',
                  room != null
                      ? '${room.nom} (${room.batiment}, ${room.capacite} places)'
                      : session.salleNom,
                  subtitleColor),
              _detailRow(Icons.calendar_today_outlined, 'Date', dateStr,
                  subtitleColor),
              _detailRow(
                  Icons.access_time_rounded,
                  'Horaires',
                  '${session.heureDebut} → ${session.heureFin} (${session.durationHours.toStringAsFixed(1)}h)',
                  subtitleColor),
              _detailRow(Icons.class_outlined, 'Classe & Groupe',
                  '${session.classe} • ${session.groupe}', subtitleColor),
              if (session.notes.isNotEmpty)
                _detailRow(Icons.notes_rounded, 'Notes / Contenu',
                    session.notes, subtitleColor),
              const SizedBox(height: 18),
              if (!UserSessionController().canManageCoursesAndSchedule)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryCyan.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline_rounded,
                          size: 18, color: AppTheme.secondaryCyan),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Consultation en lecture seule (${UserSessionController().roleLabel}).',
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Modifier'),
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  SessionFormScreen(sessionToEdit: session),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.statusError,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Supprimer'),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Supprimer la séance ?'),
                              content: Text(
                                  'Voulez-vous supprimer la séance de ${session.matiereLibelle} (${session.heureDebut}-${session.heureFin}) ?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Annuler'),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.statusError),
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Supprimer'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            try {
                              await repo.deleteSession(session.id);
                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Séance supprimée'),
                                    backgroundColor: AppTheme.statusActive,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(e
                                        .toString()
                                        .replaceAll('Exception: ', '')),
                                    backgroundColor: AppTheme.statusError,
                                  ),
                                );
                              }
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(
      IconData icon, String label, String value, Color subtitleColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.secondaryCyan),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(fontSize: 11.5, color: subtitleColor)),
                const SizedBox(height: 1),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
