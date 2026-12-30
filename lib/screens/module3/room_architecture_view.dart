import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../services/user_session_controller.dart';
import '../../theme/app_theme.dart';
import 'session_detail_sheet.dart';
import 'session_form_screen.dart';

class RoomArchitectureView extends StatefulWidget {
  final bool showHourlyMatrix;
  final List<RoomModel> rooms;

  const RoomArchitectureView({
    super.key,
    required this.showHourlyMatrix,
    required this.rooms,
  });

  @override
  State<RoomArchitectureView> createState() => _RoomArchitectureViewState();
}

class _RoomArchitectureViewState extends State<RoomArchitectureView> {
  final CourseScheduleRepository _repo = CourseScheduleRepository();

  DateTime _selectedDate = DateTime.now();
  int _selectedSlotIndex = 0; // 0..3 = standard slots, -1 = custom
  String _customStart = '08:30';
  String _customEnd = '10:30';
  String? _selectedBuilding;
  String _statusFilter = 'all'; // all, free, busy, maint

  String get _activeStart => _selectedSlotIndex >= 0
      ? CourseScheduleRepository.standardTimeSlots[_selectedSlotIndex][0]
      : _customStart;

  String get _activeEnd => _selectedSlotIndex >= 0
      ? CourseScheduleRepository.standardTimeSlots[_selectedSlotIndex][1]
      : _customEnd;

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _weekdayName(DateTime d) {
    const names = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];
    return names[d.weekday - 1];
  }

  Future<void> _pickCustomSlot() async {
    final startPicked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 30),
      helpText: 'Heure de début',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (startPicked == null || !mounted) return;

    final endPicked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (startPicked.hour + 2).clamp(0, 23),
        minute: startPicked.minute,
      ),
      helpText: 'Heure de fin',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (endPicked == null || !mounted) return;

    final sMin = startPicked.hour * 60 + startPicked.minute;
    final eMin = endPicked.hour * 60 + endPicked.minute;
    if (eMin <= sMin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'L\'heure de fin doit être postérieure à l\'heure de début.'),
          backgroundColor: AppTheme.statusError,
        ),
      );
      return;
    }

    String fmtT(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    setState(() {
      _selectedSlotIndex = -1;
      _customStart = fmtT(startPicked);
      _customEnd = fmtT(endPicked);
    });
  }

  void _openRoomInspectorSheet(RoomModel room) {
    final daySessions = _repo.getRoomSessionsForDay(room.id, _selectedDate);
    final occupying =
        _repo.getRoomOccupationAt(room.id, _selectedDate, _activeStart, _activeEnd);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryCyan.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(room.type.icon,
                          color: AppTheme.secondaryCyan, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(room.nom,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(
                            '${room.code} • ${room.batiment} • ${room.capacite} places',
                            style:
                                TextStyle(fontSize: 12.5, color: subtitleColor),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Disponibilités par heure — ${_weekdayName(_selectedDate)} ${_fmtDate(_selectedDate)}',
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ...CourseScheduleRepository.standardTimeSlots.map((slot) {
                  final sStart = slot[0];
                  final sEnd = slot[1];
                  final occ = _repo.getRoomOccupationAt(
                      room.id, _selectedDate, sStart, sEnd);
                  final isFree = room.disponible && occ == null;
                  final statusColor = !room.disponible
                      ? AppTheme.statusSuspended
                      : (occ == null
                          ? AppTheme.statusActive
                          : AppTheme.statusError);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        isFree
                            ? Icons.check_circle_outline
                            : (room.disponible
                                ? Icons.event_busy_outlined
                                : Icons.build_circle_outlined),
                        color: statusColor,
                      ),
                      title: Text(
                        '$sStart - $sEnd',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      subtitle: Text(
                        !room.disponible
                            ? 'Salle indisponible'
                            : (occ != null
                                ? '${occ.matiereCode} • ${occ.classe} (${occ.enseignantNom})'
                                : 'Créneau libre'),
                        style: TextStyle(fontSize: 12, color: subtitleColor),
                      ),
                      trailing: isFree
                          ? (UserSessionController().canManageCoursesAndSchedule
                              ? TextButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => SessionFormScreen(
                                          initialDate: _selectedDate,
                                          initialRoomId: room.id,
                                          initialStartTime: sStart,
                                          initialEndTime: sEnd,
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Réserver'),
                                )
                              : const Text('Libre',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.statusActive,
                                      fontWeight: FontWeight.w700)))
                          : (occ != null
                              ? TextButton(
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(24)),
                                      ),
                                      builder: (_) =>
                                          SessionDetailSheet(session: occ),
                                    );
                                  },
                                  child: const Text('Détails'),
                                )
                              : null),
                    ),
                  );
                }),
                if (daySessions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Total séances du jour : ${daySessions.length}',
                    style: TextStyle(fontSize: 12, color: subtitleColor),
                  ),
                ],
                const SizedBox(height: 12),
                if (UserSessionController().canManageSubjectsAndRooms) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: Icon(
                        room.disponible
                            ? Icons.build_circle_outlined
                            : Icons.check_circle_outline,
                        color: room.disponible
                            ? AppTheme.statusSuspended
                            : AppTheme.statusActive,
                      ),
                      label: Text(
                        room.disponible
                            ? 'Mettre la salle en maintenance (Indisponible)'
                            : 'Réouvrir la salle (Disponible)',
                      ),
                      onPressed: () async {
                        try {
                          await _repo.updateRoom(
                              room.copyWith(disponible: !room.disponible));
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(room.disponible
                                    ? '${room.nom} marquée indisponible'
                                    : '${room.nom} réouverte'),
                                backgroundColor: AppTheme.statusActive,
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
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
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (room.disponible &&
                    occupying == null &&
                    UserSessionController().canManageCoursesAndSchedule)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add_alarm_rounded),
                      label: Text(
                          'Planifier sur $_activeStart - $_activeEnd'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SessionFormScreen(
                              initialDate: _selectedDate,
                              initialRoomId: room.id,
                              initialStartTime: _activeStart,
                              initialEndTime: _activeEnd,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final buildingRooms = _selectedBuilding == null
        ? widget.rooms
        : widget.rooms.where((r) => r.batiment == _selectedBuilding).toList();

    final filteredRooms = buildingRooms.where((r) {
      if (_statusFilter == 'all') return true;
      final occ = _repo.getRoomOccupationAt(
          r.id, _selectedDate, _activeStart, _activeEnd);
      if (_statusFilter == 'maint') return !r.disponible;
      if (_statusFilter == 'free') return r.disponible && occ == null;
      if (_statusFilter == 'busy') return r.disponible && occ != null;
      return true;
    }).toList();

    int freeCount = 0;
    int busyCount = 0;
    int maintCount = 0;
    for (final r in buildingRooms) {
      if (!r.disponible) {
        maintCount++;
      } else if (_repo.getRoomOccupationAt(
              r.id, _selectedDate, _activeStart, _activeEnd) !=
          null) {
        busyCount++;
      } else {
        freeCount++;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sélecteur Date + Créneau horaire
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: () => setState(() => _selectedDate =
                            _selectedDate.subtract(const Duration(days: 1))),
                      ),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            setState(() => _selectedDate = picked);
                          }
                        },
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 16, color: AppTheme.secondaryCyan),
                            const SizedBox(width: 6),
                            Text(
                              '${_weekdayName(_selectedDate)} ${_fmtDate(_selectedDate)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: () => setState(() => _selectedDate =
                            _selectedDate.add(const Duration(days: 1))),
                      ),
                    ],
                  ),
                  if (!widget.showHourlyMatrix) ...[
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ...List.generate(
                            CourseScheduleRepository.standardTimeSlots.length,
                            (i) {
                              final slot = CourseScheduleRepository
                                  .standardTimeSlots[i];
                              final selected = _selectedSlotIndex == i;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text('${slot[0]} - ${slot[1]}'),
                                  selected: selected,
                                  onSelected: (_) =>
                                      setState(() => _selectedSlotIndex = i),
                                ),
                              );
                            },
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.schedule_rounded,
                                size: 16, color: AppTheme.secondaryCyan),
                            label: Text(_selectedSlotIndex == -1
                                ? '$_customStart - $_customEnd'
                                : 'Heure perso'),
                            onPressed: _pickCustomSlot,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: Text('Toutes (${buildingRooms.length})'),
                          selected: _statusFilter == 'all',
                          onSelected: (_) =>
                              setState(() => _statusFilter = 'all'),
                        ),
                        ChoiceChip(
                          label: Text('Libres : $freeCount'),
                          selected: _statusFilter == 'free',
                          selectedColor:
                              AppTheme.statusActive.withOpacity(0.18),
                          onSelected: (_) =>
                              setState(() => _statusFilter = 'free'),
                        ),
                        ChoiceChip(
                          label: Text('Occupées : $busyCount'),
                          selected: _statusFilter == 'busy',
                          selectedColor: AppTheme.statusError.withOpacity(0.18),
                          onSelected: (_) =>
                              setState(() => _statusFilter = 'busy'),
                        ),
                        if (maintCount > 0)
                          ChoiceChip(
                            label: Text('Maint. : $maintCount'),
                            selected: _statusFilter == 'maint',
                            selectedColor:
                                AppTheme.statusSuspended.withOpacity(0.18),
                            onSelected: (_) =>
                                setState(() => _statusFilter = 'maint'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        // Filtre Bâtiments
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Row(
            children: [
              FilterChip(
                label: const Text('Tous bâtiments'),
                selected: _selectedBuilding == null,
                onSelected: (_) => setState(() => _selectedBuilding = null),
              ),
              const SizedBox(width: 8),
              ..._repo.availableBuildings.map((b) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(b),
                      selected: _selectedBuilding == b,
                      onSelected: (_) => setState(() =>
                          _selectedBuilding =
                              _selectedBuilding == b ? null : b),
                    ),
                  )),
            ],
          ),
        ),

        if (filteredRooms.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Aucune salle à afficher pour ce bâtiment.',
                style: TextStyle(color: subtitleColor),
              ),
            ),
          )
        else if (widget.showHourlyMatrix)
          _buildHourlyMatrix(filteredRooms, isDark, subtitleColor)
        else
          _buildArchitecturalBlueprint(filteredRooms, isDark, subtitleColor),
      ],
    );
  }

  // ===========================================================================
  // MAQUETTE / PLAN ARCHITECTURAL STYLE STADE (ADMINISTRATION AU CENTRE)
  // ===========================================================================
  bool _isNearAdmin(RoomModel r) {
    final b = r.batiment.toLowerCase();
    return b.contains('central') || b.contains('bâtiment a') || b.contains('batiment a');
  }

  Widget _buildArchitecturalBlueprint(
      List<RoomModel> rooms, bool isDark, Color subtitleColor) {
    final centralRooms = rooms.where(_isNearAdmin).toList();
    final outerRooms = rooms.where((r) => !_isNearAdmin(r)).toList();

    final blueprintBg =
        isDark ? const Color(0xFF0B162C) : const Color(0xFFF8FBFF);
    final gridColor = isDark
        ? AppTheme.secondaryCyan.withOpacity(0.08)
        : AppTheme.primaryBlue.withOpacity(0.07);
    final blueprintBorder = isDark
        ? AppTheme.secondaryCyan.withOpacity(0.35)
        : AppTheme.primaryBlue.withOpacity(0.28);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: blueprintBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: blueprintBorder, width: 1.6),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: CustomPaint(
                painter: _BlueprintGridPainter(gridColor: gridColor),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'PLAN STADE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'PLAN ARCHITECTURAL • ADMINISTRATION AU CENTRE',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                letterSpacing: 0.4,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Text(
                            '$_activeStart - $_activeEnd',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Plan interactif style stade / hémicycle avec arcs & pastilles cliquables
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final double w = constraints.maxWidth;
                          final double h = 470;
                          final Offset center = Offset(w / 2, h * 0.56);
                          final double outerRadius = math.min(w * 0.44, h * 0.48);

                          return SizedBox(
                            width: w,
                            height: h,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // Dessin des arcs noirs du stade & balcons
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _StadiumArcPainter(
                                      isDark: isDark,
                                      center: center,
                                      outerRadius: outerRadius,
                                    ),
                                  ),
                                ),

                                // Pastilles circulaires des ailes périphériques sur l'arc supérieur
                                ...List.generate(outerRooms.length, (i) {
                                  final room = outerRooms[i];
                                  final t = outerRooms.length == 1
                                      ? 0.5
                                      : i / (outerRooms.length - 1);
                                  // Arc de -158° à -22° (en haut en hémicycle)
                                  final angle =
                                      (-158 + t * 136) * math.pi / 180.0;
                                  final rArc = outerRadius * 0.84;
                                  final dx = center.dx + rArc * math.cos(angle);
                                  final dy = center.dy + rArc * math.sin(angle);
                                  return Positioned(
                                    left: dx - 24,
                                    top: dy - 22,
                                    child: _buildStadiumRoomPod(
                                      room,
                                      isDark,
                                      subtitleColor,
                                    ),
                                  );
                                }),

                                // Zone Centrale (Proche Administration) : pastilles au parterre central
                                Positioned(
                                  left: w * 0.12,
                                  right: w * 0.12,
                                  top: center.dy - outerRadius * 0.36,
                                  bottom: 62,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF111C33)
                                              .withOpacity(0.92)
                                          : Colors.white.withOpacity(0.94),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isDark
                                            ? AppTheme.secondaryCyan
                                            : const Color(0xFF0F172A),
                                        width: 1.8,
                                      ),
                                    ),
                                    child: SingleChildScrollView(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 3),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0F172A),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              'ZONE CENTRALE — PROCHE ADMINISTRATION (${centralRooms.length})',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.7,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            alignment: WrapAlignment.center,
                                            spacing: 12,
                                            runSpacing: 8,
                                            children: centralRooms
                                                .map((room) =>
                                                    _buildStadiumRoomPod(
                                                      room,
                                                      isDark,
                                                      subtitleColor,
                                                    ))
                                                .toList(),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // Noyau central Administration (en bas au centre, accès vert comme sur un plan de stade)
                                Positioned(
                                  left: w * 0.18,
                                  right: w * 0.18,
                                  bottom: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF0F172A),
                                          AppTheme.primaryBlue,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(28),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.primaryBlue
                                              .withOpacity(0.28),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.exit_to_app_rounded,
                                            color: AppTheme.statusActive,
                                            size: 18),
                                        SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'ADMINISTRATION & DIRECTION CENTRALE',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.7,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Détail rapide cliquable des salles affichées sur le plan
          _buildWingRow(rooms, isDark, subtitleColor),
        ],
      ),
    );
  }

  Widget _buildStadiumRoomPod(
      RoomModel room, bool isDark, Color subtitleColor) {
    final occ = _repo.getRoomOccupationAt(
        room.id, _selectedDate, _activeStart, _activeEnd);
    final Color podColor = !room.disponible
        ? AppTheme.statusSuspended
        : (occ == null ? AppTheme.statusActive : AppTheme.statusError);
    final String statusText = !room.disponible
        ? 'Maintenance'
        : (occ == null ? 'Libre' : 'Occupée (${occ.classe})');

    return Tooltip(
      message: '${room.nom} • ${room.capacite} pl. • $statusText',
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _openRoomInspectorSheet(room),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: podColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: podColor.withOpacity(0.35),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  room.code.length > 5 ? room.code.substring(0, 5) : room.code,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withOpacity(0.55)
                    : Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                room.code,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWingRow(
      List<RoomModel> wingRooms, bool isDark, Color subtitleColor) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = wingRooms.length;
        final itemWidth = count == 1
            ? constraints.maxWidth
            : ((constraints.maxWidth - 10 * (count - 1)) / count)
                .clamp(140.0, constraints.maxWidth);

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: wingRooms.map((room) {
            final occ = _repo.getRoomOccupationAt(
                room.id, _selectedDate, _activeStart, _activeEnd);
            final Color stateColor = !room.disponible
                ? AppTheme.statusSuspended
                : (occ == null ? AppTheme.statusActive : AppTheme.statusError);
            final String stateLabel = !room.disponible
                ? 'MAINT.'
                : (occ == null ? 'LIBRE' : 'OCCUPÉE');

            return SizedBox(
              width: wingRooms.length <= 2 && constraints.maxWidth > 320
                  ? (room.type == RoomType.amphi
                      ? constraints.maxWidth
                      : itemWidth)
                  : (constraints.maxWidth > 340
                      ? (constraints.maxWidth - 10) / 2
                      : constraints.maxWidth),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openRoomInspectorSheet(room),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.cardDark.withOpacity(0.92)
                        : Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: stateColor.withOpacity(0.75), width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: stateColor.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(room.type.icon, size: 16, color: stateColor),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              room.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: stateColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              stateLabel,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: stateColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        room.nom,
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${room.type.label} • ${room.capacite} pl.',
                        style: TextStyle(fontSize: 11, color: subtitleColor),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 5),
                        decoration: BoxDecoration(
                          color: stateColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          !room.disponible
                              ? 'Maintenance / Fermée'
                              : (occ != null
                                  ? '${occ.matiereCode} • ${occ.classe}\n${occ.enseignantNom}'
                                  : (UserSessionController()
                                          .canManageCoursesAndSchedule
                                      ? 'Disponible • Toucher pour réserver'
                                      : 'Disponible • Consultation')),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: occ != null ? null : stateColor,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ===========================================================================
  // GRILLE HORAIRE DES DISPONIBILITÉS (SALLES × CRÉNEAUX PAR HEURE)
  // ===========================================================================
  Widget _buildHourlyMatrix(
      List<RoomModel> rooms, bool isDark, Color subtitleColor) {
    final slots = CourseScheduleRepository.standardTimeSlots;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: DataTable(
            headingRowHeight: 42,
            dataRowMinHeight: 54,
            dataRowMaxHeight: 68,
            columnSpacing: 16,
            columns: [
              const DataColumn(
                label: Text('Salle',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              ...slots.map((s) => DataColumn(
                    label: Text('${s[0]}\n${s[1]}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12)),
                  )),
            ],
            rows: rooms.map((room) {
              return DataRow(
                cells: [
                  DataCell(
                    onTap: () => _openRoomInspectorSheet(room),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(room.code,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${room.capacite} pl. • ${room.batiment}',
                            style:
                                TextStyle(fontSize: 10.5, color: subtitleColor)),
                      ],
                    ),
                  ),
                  ...slots.map((slot) {
                    final occ = _repo.getRoomOccupationAt(
                        room.id, _selectedDate, slot[0], slot[1]);
                    final isFree = room.disponible && occ == null;
                    final color = !room.disponible
                        ? AppTheme.statusSuspended
                        : (occ == null
                            ? AppTheme.statusActive
                            : AppTheme.statusError);

                    return DataCell(
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          if (isFree &&
                              UserSessionController()
                                  .canManageCoursesAndSchedule) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SessionFormScreen(
                                  initialDate: _selectedDate,
                                  initialRoomId: room.id,
                                  initialStartTime: slot[0],
                                  initialEndTime: slot[1],
                                ),
                              ),
                            );
                          } else if (occ != null) {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(24)),
                              ),
                              builder: (_) => SessionDetailSheet(session: occ),
                            );
                          }
                        },
                        child: Container(
                          width: 108,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: color.withOpacity(0.45)),
                          ),
                          child: Text(
                            !room.disponible
                                ? 'Maint.'
                                : (occ != null
                                    ? '${occ.matiereCode}\n${occ.classe}'
                                    : '+ Libre'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _legendPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BlueprintGridPainter extends CustomPainter {
  final Color gridColor;
  _BlueprintGridPainter({required this.gridColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    const step = 22.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BlueprintGridPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor;
}

class _StadiumArcPainter extends CustomPainter {
  final bool isDark;
  final Offset center;
  final double outerRadius;

  _StadiumArcPainter({
    required this.isDark,
    required this.center,
    required this.outerRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outerWallPaint = Paint()
      ..color = isDark ? AppTheme.secondaryCyan : const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;

    final innerWallPaint = Paint()
      ..color = (isDark ? AppTheme.secondaryCyan : const Color(0xFF0F172A))
          .withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final bandFillPaint = Paint()
      ..color = (isDark ? AppTheme.primaryBlue : const Color(0xFFCBD5E1))
          .withOpacity(0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 54.0;

    const startAngle = -165 * math.pi / 180.0;
    const sweepAngle = 150 * math.pi / 180.0;

    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final bandRect = Rect.fromCircle(center: center, radius: outerRadius * 0.84);
    final innerRect = Rect.fromCircle(center: center, radius: outerRadius * 0.68);

    canvas.drawArc(bandRect, startAngle, sweepAngle, false, bandFillPaint);
    canvas.drawArc(outerRect, startAngle, sweepAngle, false, outerWallPaint);
    canvas.drawArc(innerRect, startAngle, sweepAngle, false, innerWallPaint);

    // Ailes latérales gauche & droite
    final wingPaint = Paint()
      ..color = isDark ? AppTheme.secondaryCyan : const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final leftWingRect =
        Rect.fromCircle(center: center, radius: outerRadius * 0.72);
    canvas.drawArc(leftWingRect, 145 * math.pi / 180.0, 32 * math.pi / 180.0,
        false, wingPaint);
    canvas.drawArc(leftWingRect, 3 * math.pi / 180.0, 32 * math.pi / 180.0,
        false, wingPaint);
  }

  @override
  bool shouldRepaint(covariant _StadiumArcPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.center != center ||
      oldDelegate.outerRadius != outerRadius;
}
