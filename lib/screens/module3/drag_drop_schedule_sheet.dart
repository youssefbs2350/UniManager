import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../theme/app_theme.dart';

class DragDropScheduleSheet extends StatefulWidget {
  final DateTime weekStart;

  const DragDropScheduleSheet({super.key, required this.weekStart});

  @override
  State<DragDropScheduleSheet> createState() => _DragDropScheduleSheetState();
}

class _DragDropScheduleSheetState extends State<DragDropScheduleSheet> {
  final CourseScheduleRepository _repo = CourseScheduleRepository();

  late String _selectedClasse;
  late String _selectedRoomId;
  String? _liveConflictBanner;

  @override
  void initState() {
    super.initState();
    final classes = _repo.availableClasses;
    _selectedClasse = classes.isNotEmpty ? classes.first : 'L3-GL-A';
    final availRooms = _repo.rooms.where((r) => r.disponible).toList();
    _selectedRoomId = availRooms.isNotEmpty
        ? availRooms.first.id
        : (_repo.rooms.isNotEmpty ? _repo.rooms.first.id : '');
  }

  List<CourseModel> get _classCourses {
    final matching = _repo.courses
        .where((c) => c.classe.toLowerCase() == _selectedClasse.toLowerCase())
        .toList();
    return matching.isNotEmpty ? matching : _repo.courses;
  }

  ScheduleSessionModel _buildCandidateFromPayload(
    Object payload,
    DateTime day,
    String start,
    String end,
  ) {
    final room = _repo.getRoomById(_selectedRoomId);
    if (payload is ScheduleSessionModel) {
      return ScheduleSessionModel(
        id: payload.id,
        coursId: payload.coursId,
        matiereId: payload.matiereId,
        matiereCode: payload.matiereCode,
        matiereLibelle: payload.matiereLibelle,
        classe: payload.classe,
        groupe: payload.groupe,
        enseignantId: payload.enseignantId,
        enseignantNom: payload.enseignantNom,
        salleId: _selectedRoomId.isNotEmpty ? _selectedRoomId : payload.salleId,
        salleNom: room?.nom ?? payload.salleNom,
        date: day,
        heureDebut: start,
        heureFin: end,
        typeSeance: payload.typeSeance,
        statut: payload.statut,
        notes: payload.notes,
      );
    }
    final course = payload as CourseModel;
    return ScheduleSessionModel(
      id: 'ses_${DateTime.now().microsecondsSinceEpoch}',
      coursId: course.id,
      matiereId: course.matiereId,
      matiereCode: course.matiereCode,
      matiereLibelle: course.matiereLibelle,
      classe: _selectedClasse,
      groupe: course.groupe,
      enseignantId: course.enseignantId,
      enseignantNom: course.enseignantNom,
      salleId: _selectedRoomId,
      salleNom: room?.nom ?? '',
      date: day,
      heureDebut: start,
      heureFin: end,
      typeSeance: room?.type == RoomType.labo_info
          ? SessionType.TP
          : SessionType.CM,
      statut: SessionStatus.planifiee,
    );
  }

  List<String> _checkSlotConflicts(
    Object payload,
    DateTime day,
    String start,
    String end,
  ) {
    final candidate = _buildCandidateFromPayload(payload, day, start, end);
    final excludeId = payload is ScheduleSessionModel ? payload.id : null;
    return _repo.checkCandidateConflicts(candidate, excludeSessionId: excludeId);
  }

  Future<void> _handleDrop(
    Object payload,
    DateTime day,
    String start,
    String end,
  ) async {
    final candidate = _buildCandidateFromPayload(payload, day, start, end);
    try {
      if (payload is ScheduleSessionModel) {
        await _repo.updateSession(candidate);
      } else {
        await _repo.addSession(candidate);
      }
      if (mounted) {
        setState(() => _liveConflictBanner = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Séance placée : ${candidate.matiereCode} (${candidate.heureDebut}-${candidate.heureFin})'),
            backgroundColor: AppTheme.statusActive,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceAll('Exception: ', '');
        setState(() => _liveConflictBanner = msg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppTheme.statusError),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final weekdayNames = const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final startDay = DateTime(
      widget.weekStart.year,
      widget.weekStart.month,
      widget.weekStart.day,
    );
    // Jours ouvrables (Lun..Sam) à partir d'aujourd'hui jusqu'à la semaine prochaine (+7 jours)
    final days = <DateTime>[];
    for (int offset = 0; offset <= 7; offset++) {
      final d = startDay.add(Duration(days: offset));
      if (d.weekday != DateTime.sunday) {
        days.add(d);
      }
    }

    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final classes = _repo.availableClasses;
        if (!classes.contains(_selectedClasse) && classes.isNotEmpty) {
          _selectedClasse = classes.first;
        }
        final rooms = _repo.rooms.where((r) => r.disponible).toList();
        if (!rooms.any((r) => r.id == _selectedRoomId) && rooms.isNotEmpty) {
          _selectedRoomId = rooms.first.id;
        }

        final weekSessions = _repo.filterSessions(
          startDate: days.first,
          endDate: days.last,
          classe: _selectedClasse,
        );

        return DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.65,
          maxChildSize: 0.96,
          expand: false,
          builder: (_, scrollCtrl) => Scaffold(
            appBar: AppBar(
              title: const Text('Préparation Emploi (Drag & Drop)'),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            body: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _selectedClasse,
                        decoration: const InputDecoration(
                          labelText: 'Classe (Preview)',
                          prefixIcon: Icon(Icons.class_outlined),
                        ),
                        items: classes
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _selectedClasse = v;
                              _liveConflictBanner = null;
                            });
                          }
                        },
                      ),
                    ),
                    SizedBox(
                      width: 250,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            rooms.any((r) => r.id == _selectedRoomId)
                                ? _selectedRoomId
                                : null,
                        decoration: const InputDecoration(
                          labelText: 'Salle cible',
                          prefixIcon: Icon(Icons.meeting_room_outlined),
                        ),
                        items: rooms
                            .map((r) => DropdownMenuItem(
                                value: r.id,
                                child: Text('${r.nom} (${r.capacite} pl.)')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _selectedRoomId = v;
                              _liveConflictBanner = null;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_liveConflictBanner != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.statusError.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.statusError),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.block_rounded,
                            color: AppTheme.statusError, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _liveConflictBanner!,
                            style: const TextStyle(
                              color: AppTheme.statusError,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Text(
                  '1. Glissez une matière vers un créneau (vert = valide, rouge = conflit bloqué) :',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _classCourses.map((course) {
                    final chipCard = Material(
                      elevation: 3,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${course.matiereCode} • ${course.enseignantNom}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12),
                        ),
                      ),
                    );

                    return Draggable<Object>(
                      data: course,
                      feedback: chipCard,
                      childWhenDragging: Opacity(
                        opacity: 0.4,
                        child: Chip(
                          avatar: const Icon(Icons.drag_indicator, size: 16),
                          label: Text(
                              '${course.matiereCode} - ${course.matiereLibelle}'),
                        ),
                      ),
                      child: Chip(
                        avatar: const Icon(Icons.drag_indicator,
                            size: 16, color: AppTheme.primaryBlue),
                        label: Text(
                            '${course.matiereCode} • ${course.matiereLibelle} (${course.enseignantNom})'),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  '2. Grille Preview $_selectedClasse • Du ${days.first.day.toString().padLeft(2, '0')}/${days.first.month.toString().padLeft(2, '0')} au ${days.last.day.toString().padLeft(2, '0')}/${days.last.month.toString().padLeft(2, '0')} (${weekSessions.length} séance(s))',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 12,
                    dataRowMinHeight: 74,
                    dataRowMaxHeight: 92,
                    columns: [
                      const DataColumn(label: Text('Créneau')),
                      ...List.generate(
                        days.length,
                        (i) => DataColumn(
                          label: Text(
                              '${weekdayNames[days[i].weekday - 1]} ${days[i].day.toString().padLeft(2, '0')}/${days[i].month.toString().padLeft(2, '0')}'),
                        ),
                      ),
                    ],
                    rows: CourseScheduleRepository.standardTimeSlots.map((slot) {
                      final start = slot[0];
                      final end = slot[1];
                      return DataRow(
                        cells: [
                          DataCell(Text('$start\n$end',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 12))),
                          ...days.map((day) {
                            final existing = weekSessions.where((s) =>
                                s.date.year == day.year &&
                                s.date.month == day.month &&
                                s.date.day == day.day &&
                                s.heureDebut == start &&
                                s.statut != SessionStatus.annulee).firstOrNull;

                            return DataCell(
                              DragTarget<Object>(
                                onWillAcceptWithDetails: (details) {
                                  final conflicts = _checkSlotConflicts(
                                      details.data, day, start, end);
                                  if (conflicts.isNotEmpty) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      if (mounted) {
                                        setState(() => _liveConflictBanner =
                                            conflicts.first);
                                      }
                                    });
                                    return false;
                                  }
                                  return true;
                                },
                                onAcceptWithDetails: (details) =>
                                    _handleDrop(details.data, day, start, end),
                                builder: (ctx, candidateData, rejectedData) {
                                  final isAccepting = candidateData.isNotEmpty;
                                  final isRejected = rejectedData.isNotEmpty;

                                  final borderColor = isRejected
                                      ? AppTheme.statusError
                                      : (isAccepting
                                          ? AppTheme.statusActive
                                          : (existing != null
                                              ? AppTheme.primaryBlue
                                                  .withValues(alpha: 0.45)
                                              : Colors.grey
                                                  .withValues(alpha: 0.3)));

                                  final bgColor = isRejected
                                      ? AppTheme.statusError
                                          .withValues(alpha: 0.16)
                                      : (isAccepting
                                          ? AppTheme.statusActive
                                              .withValues(alpha: 0.16)
                                          : (existing != null
                                              ? (isDark
                                                  ? AppTheme.cardDark
                                                  : AppTheme.primaryBlue
                                                      .withValues(alpha: 0.08))
                                              : Colors.transparent));

                                  Widget cellChild;
                                  if (isRejected) {
                                    cellChild = const Center(
                                      child: Icon(Icons.block_rounded,
                                          color: AppTheme.statusError),
                                    );
                                  } else if (existing != null) {
                                    cellChild = Draggable<Object>(
                                      data: existing,
                                      feedback: Material(
                                        elevation: 4,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          color: AppTheme.primaryBlue,
                                          child: Text(existing.matiereCode,
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            existing.matiereCode,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 12),
                                          ),
                                          Text(
                                            existing.salleNom,
                                            style: const TextStyle(fontSize: 10),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            existing.enseignantNom,
                                            style: const TextStyle(fontSize: 10),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    );
                                  } else {
                                    cellChild = Center(
                                      child: Text(
                                        isAccepting ? 'Déposer' : 'Libre',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isAccepting
                                              ? AppTheme.statusActive
                                              : const Color(0xFF94A3B8),
                                          fontWeight: isAccepting
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    );
                                  }

                                  return Container(
                                    width: 132,
                                    height: 68,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: bgColor,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: borderColor, width: 1.5),
                                    ),
                                    child: cellChild,
                                  );
                                },
                              ),
                            );
                          }),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
