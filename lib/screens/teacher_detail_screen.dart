import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/teacher_model.dart';
import '../services/teacher_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/teacher_avatar.dart';
import '../widgets/teacher_badges.dart';
import 'teacher_form_screen.dart';

class TeacherDetailScreen extends StatefulWidget {
  final String teacherId;
  final int initialTabIndex;

  const TeacherDetailScreen({
    super.key,
    required this.teacherId,
    this.initialTabIndex = 0,
  });

  @override
  State<TeacherDetailScreen> createState() => _TeacherDetailScreenState();
}

class _TeacherDetailScreenState extends State<TeacherDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TeacherRepository _repo = TeacherRepository();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar(Teacher teacher) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (res != null &&
        res.files.isNotEmpty &&
        res.files.first.bytes != null) {
      final Uint8List bytes = res.files.first.bytes!;
      final fileName = res.files.first.name;
      await _repo.uploadAvatar(teacher.id, bytes, fileName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo de profil mise à jour'),
            backgroundColor: AppTheme.statusActive,
          ),
        );
      }
    }
  }

  void _showChangeStatusSheet(Teacher teacher) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Modifier le statut administratif',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Un motif obligatoire est requis pour placer un enseignant en congé ou inactif.',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              ...TeacherStatus.values.map((status) {
                final isCurrent = teacher.statut == status;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isCurrent
                          ? AppTheme.secondaryCyan
                          : AppTheme.cardBorder,
                      width: isCurrent ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading:
                        TeacherStatusBadge(status: status, isCompact: true),
                    title: Text(
                      status.label,
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.w600,
                      ),
                    ),
                    trailing: isCurrent
                        ? const Icon(Icons.check, color: AppTheme.secondaryCyan)
                        : null,
                    onTap: () async {
                      final nav = Navigator.of(ctx);
                      final messenger = ScaffoldMessenger.of(context);
                      String? reason;
                      if (status != TeacherStatus.actif) {
                        nav.pop();
                        reason = await _askReasonDialog(
                          title: 'Motif (${status.label})',
                          currentReason: teacher.statusReason,
                        );
                        if (reason == null || reason.trim().isEmpty) return;
                      } else {
                        nav.pop();
                      }
                      try {
                        await _repo.updateStatus(
                          teacher.id,
                          status,
                          reason: reason,
                        );
                        messenger.showSnackBar(
                          SnackBar(
                            content:
                                Text('Statut mis à jour : ${status.label}'),
                            backgroundColor: AppTheme.statusActive,
                          ),
                        );
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                                e.toString().replaceAll('Exception: ', '')),
                            backgroundColor: AppTheme.statusError,
                          ),
                        );
                      }
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _askReasonDialog({
    required String title,
    String? currentReason,
  }) {
    final controller = TextEditingController(text: currentReason ?? '');
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Motif obligatoire *',
            hintText: 'Ex: Congé sabbatique, congé maladie, détachement...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(ctx, controller.text.trim());
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Teacher teacher) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text(
          'Voulez-vous supprimer définitivement la fiche de ${teacher.displayName} (${teacher.matricule}) ? Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.statusError),
            onPressed: () async {
              final dialogNav = Navigator.of(ctx);
              final rootNav = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              await _repo.deleteTeacher(teacher.id);
              dialogNav.pop();
              rootNav.pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('Fiche enseignant supprimée')),
              );
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showAddAssignmentDialog(Teacher teacher) {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    CourseSessionType sessionType = CourseSessionType.cm;
    String selectedDept = teacher.departement;
    String selectedClass =
        _repo.getClassesForDepartement(selectedDept).first;
    String selectedDay = 'Lundi';
    String selectedSlot = ScheduleConstants.timeSlots.first;
    String selectedRoom = _repo.availableRooms.first;
    double weeklyHours = 3.0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final classes = _repo.getClassesForDepartement(selectedDept);
          if (!classes.contains(selectedClass)) {
            selectedClass = classes.first;
          }
          final slotOverlap = teacher.assignmentsAt(selectedDay, selectedSlot);
          final slotAvail = teacher.availabilityFor(selectedDay, selectedSlot);
          final roomClash = _repo.findRoomConflict(
            day: selectedDay,
            timeSlot: selectedSlot,
            room: selectedRoom,
          );
          final projectedHours = teacher.assignedWeeklyHours + weeklyHours;
          final willOverload = projectedHours > teacher.maxWeeklyHours;

          return AlertDialog(
            title: const Text('Affecter un cours / séance'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: TextField(
                          controller: codeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Code',
                            hintText: 'GL305',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Matière *',
                            hintText: 'Ex: DevOps',
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<CourseSessionType>(
                          initialValue: sessionType,
                          decoration: const InputDecoration(
                              labelText: 'Type', isDense: true),
                          items: CourseSessionType.values
                              .map((t) => DropdownMenuItem(
                                  value: t, child: Text(t.label)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => sessionType = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<double>(
                          initialValue: weeklyHours,
                          decoration: const InputDecoration(
                              labelText: 'Vol. /sem', isDense: true),
                          items: const [1.5, 3.0, 4.5, 6.0]
                              .map((h) => DropdownMenuItem(
                                  value: h, child: Text('${h}h')))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => weeklyHours = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDept,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Filière', isDense: true),
                    items: _repo.availableDepartements
                        .map((d) => DropdownMenuItem(
                              value: d,
                              child: Text(d, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() {
                          selectedDept = v;
                          selectedClass =
                              _repo.getClassesForDepartement(v).first;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('dlg_cls_$selectedDept'),
                          initialValue: selectedClass,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Classe', isDense: true),
                          items: classes
                              .map((c) =>
                                  DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => selectedClass = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedRoom,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Salle', isDense: true),
                          items: _repo.availableRooms
                              .map((r) =>
                                  DropdownMenuItem(value: r, child: Text(r)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => selectedRoom = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedDay,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Jour', isDense: true),
                          items: ScheduleConstants.days
                              .map((d) =>
                                  DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => selectedDay = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedSlot,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Créneau', isDense: true),
                          items: ScheduleConstants.timeSlots
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => selectedSlot = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Pré-diagnostic en temps réel
                  if (slotOverlap.isNotEmpty)
                    _dialogAlert(
                      'Conflit horaire : déjà occupé par ${slotOverlap.first.subjectName} (${slotOverlap.first.className}).',
                      AppTheme.statusError,
                    ),
                  if (slotAvail == AvailabilityState.indisponible)
                    _dialogAlert(
                      'Attention : créneau marqué indisponible par l\'enseignant.',
                      AppTheme.statusSuspended,
                    ),
                  if (roomClash != null)
                    _dialogAlert(
                      'Conflit de salle : $selectedRoom occupée par ${roomClash.className}.',
                      AppTheme.statusError,
                    ),
                  if (willOverload)
                    _dialogAlert(
                      'Surcharge : charge projetée ${projectedHours.toStringAsFixed(1)}h / ${teacher.maxWeeklyHours.toStringAsFixed(1)}h.',
                      AppTheme.statusSuspended,
                    ),
                  if (slotOverlap.isEmpty &&
                      slotAvail != AvailabilityState.indisponible &&
                      roomClash == null &&
                      !willOverload)
                    _dialogAlert(
                      'Créneau libre • Charge projetée : ${projectedHours.toStringAsFixed(1)}h / ${teacher.maxWeeklyHours.toStringAsFixed(1)}h',
                      AppTheme.statusActive,
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final code = codeCtrl.text.trim().isEmpty
                      ? 'UE-${DateTime.now().second}'
                      : codeCtrl.text.trim().toUpperCase();
                  final nav = Navigator.of(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  await _repo.addAssignment(
                    teacher.id,
                    TeacherCourseAssignment(
                      id: 'asg_${DateTime.now().millisecondsSinceEpoch}',
                      subjectCode: code,
                      subjectName: name,
                      sessionType: sessionType,
                      filiere: selectedDept,
                      className: selectedClass,
                      day: selectedDay,
                      timeSlot: selectedSlot,
                      room: selectedRoom,
                      weeklyHours: weeklyHours,
                    ),
                  );
                  nav.pop();
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Séance ajoutée au planning enseignant'),
                      backgroundColor: AppTheme.statusActive,
                    ),
                  );
                },
                child: const Text('Affecter'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _dialogAlert(String text, Color color) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  void _showUploadDocumentDialog(Teacher teacher) {
    final titleCtrl = TextEditingController();
    String category = 'Diplôme';
    Uint8List? bytes;
    String? fileName;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Téléverser un document'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Titre du document *',
                  hintText: 'Ex: Doctorat, Contrat 2026...',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: const ['CV', 'Diplôme', 'Contrat', 'Nomination', 'Attestation']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => category = v);
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.attach_file),
                label: Text(
                  fileName ?? 'Choisir un fichier (PDF / Image)',
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: () async {
                  final res = await FilePicker.platform.pickFiles(
                    withData: true,
                    type: FileType.custom,
                    allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'doc', 'docx'],
                  );
                  if (res != null &&
                      res.files.isNotEmpty &&
                      res.files.first.bytes != null) {
                    setDialogState(() {
                      bytes = res.files.first.bytes;
                      fileName = res.files.first.name;
                      if (titleCtrl.text.trim().isEmpty) {
                        titleCtrl.text = fileName!;
                      }
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty || fileName == null) return;
                final nav = Navigator.of(ctx);
                final messenger = ScaffoldMessenger.of(context);
                await _repo.uploadDocument(
                  teacher.id,
                  title: titleCtrl.text.trim(),
                  category: category,
                  bytes: bytes ?? Uint8List(0),
                  fileName: fileName!,
                );
                nav.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Document ajouté au dossier enseignant'),
                    backgroundColor: AppTheme.statusActive,
                  ),
                );
              },
              child: const Text('Téléverser'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteDocument(Teacher teacher, TeacherDocument doc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le document'),
        content: Text('Supprimer "${doc.title}" du dossier ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.statusError),
            onPressed: () async {
              final nav = Navigator.of(ctx);
              await _repo.deleteDocument(teacher.id, doc.id);
              nav.pop();
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _repo,
      builder: (context, _) {
        final teacher = _repo.getById(widget.teacherId);
        if (teacher == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Fiche introuvable')),
            body: const Center(
              child: Text('L\'enseignant recherché n\'existe plus.'),
            ),
          );
        }

        return Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  expandedHeight: 305,
                  pinned: true,
                  title:
                      innerBoxIsScrolled ? Text(teacher.displayName) : null,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Modifier la fiche',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TeacherFormScreen(teacherToEdit: teacher),
                          ),
                        );
                      },
                    ),
                    PopupMenuButton<String>(
                      onSelected: (val) async {
                        if (val == 'photo') {
                          await _pickAndUploadAvatar(teacher);
                        } else if (val == 'status') {
                          _showChangeStatusSheet(teacher);
                        } else if (val == 'copy') {
                          final summary =
                              '${teacher.displayName} (${teacher.matricule})\n'
                              'Département: ${teacher.departement}\n'
                              'Charge: ${teacher.assignedWeeklyHours.toStringAsFixed(1)}h / ${teacher.maxWeeklyHours.toStringAsFixed(1)}h\n'
                              'Email: ${teacher.email}\n'
                              'Bureau: ${teacher.bureau}';
                          await Clipboard.setData(ClipboardData(text: summary));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Résumé enseignant copié'),
                              ),
                            );
                          }
                        } else if (val == 'archive') {
                          final messenger = ScaffoldMessenger.of(context);
                          final wasArchived = teacher.isArchived;
                          await _repo.toggleArchive(teacher.id, !wasArchived);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(wasArchived
                                  ? 'Fiche restaurée des archives'
                                  : 'Fiche archivée'),
                            ),
                          );
                        } else if (val == 'delete') {
                          _confirmDelete(teacher);
                        }
                      },
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(
                          value: 'photo',
                          child: Row(
                            children: [
                              Icon(Icons.camera_alt_outlined, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text('Changer la photo',
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'status',
                          child: Row(
                            children: [
                              Icon(Icons.swap_horiz, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text('Modifier le statut',
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'copy',
                          child: Row(
                            children: [
                              Icon(Icons.copy_all_outlined, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text('Copier la fiche résumé',
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'archive',
                          child: Row(
                            children: [
                              Icon(
                                teacher.isArchived
                                    ? Icons.unarchive_outlined
                                    : Icons.archive_outlined,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  teacher.isArchived
                                      ? 'Restaurer des archives'
                                      : 'Archiver la fiche',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline,
                                  size: 20, color: Colors.red),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Supprimer la fiche',
                                  style: TextStyle(color: Colors.red),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFF1E3A8A),
                            Color(0xFF0F172A),
                          ],
                        ),
                      ),
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 44, 20, 14),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 38,
                                    backgroundColor: Colors.white,
                                    child: TeacherAvatar(
                                      teacher: teacher,
                                      radius: 35,
                                      fontSize: 24,
                                      backgroundColor:
                                          const Color(0xFFEEF2FF),
                                      textColor: AppTheme.primaryBlue,
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: InkWell(
                                      onTap: () =>
                                          _pickAndUploadAvatar(teacher),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: const BoxDecoration(
                                          color: AppTheme.secondaryCyan,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt_rounded,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                teacher.displayName,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${teacher.grade.label} • ${teacher.departement}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  InkWell(
                                    onTap: () {
                                      Clipboard.setData(ClipboardData(
                                          text: teacher.matricule));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('Matricule copié'),
                                          duration: Duration(seconds: 1),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            teacher.matricule,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.copy,
                                              size: 12, color: Colors.white70),
                                        ],
                                      ),
                                    ),
                                  ),
                                  TeacherStatusBadge(
                                    status: teacher.statut,
                                    isCompact: true,
                                  ),
                                  TeacherContractBadge(
                                    contractType: teacher.contractType,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  bottom: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.center,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white60,
                    indicatorColor: AppTheme.secondaryCyan,
                    indicatorWeight: 3,
                    tabs: const [
                      Tab(text: 'Informations'),
                      Tab(text: 'Charges & Cours'),
                      Tab(text: 'Disponibilités'),
                      Tab(text: 'Documents'),
                    ],
                  ),
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildInfoTab(teacher),
                _buildAssignmentsTab(teacher),
                _buildAvailabilityTab(teacher),
                _buildDocumentsTab(teacher),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Onglet 1 : Informations ---

  Widget _buildInfoTab(Teacher teacher) {
    final workloadColor = teacher.isOverloaded
        ? AppTheme.statusError
        : (teacher.isNearCapacity
            ? AppTheme.statusSuspended
            : AppTheme.statusActive);

    final conflicts = _repo
        .detectAllConflicts()
        .where((c) => c.teacherId == teacher.id)
        .toList();

    final String diagTitle;
    final String diagText;
    final Color diagColor;
    if (conflicts.isNotEmpty) {
      diagTitle = '${conflicts.length} alerte${conflicts.length > 1 ? 's' : ''} détectée${conflicts.length > 1 ? 's' : ''}';
      diagText = conflicts.first.message;
      diagColor = AppTheme.statusError;
    } else if (teacher.statut == TeacherStatus.en_conge) {
      diagTitle = 'Enseignant en congé';
      diagText = teacher.statusReason ??
          'Pensez à réaffecter ses cours via l\'Affectation Intelligente.';
      diagColor = AppTheme.statusSuspended;
    } else {
      diagTitle = 'Planning & charge équilibrés';
      diagText =
          'Aucun conflit détecté. Capacité restante : ${teacher.remainingCapacityHours.toStringAsFixed(1)}h/semaine.';
      diagColor = AppTheme.statusActive;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Charge horaire
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        const Text(
                          'Charge Horaire Hebdomadaire',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: workloadColor.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        teacher.workloadLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: workloadColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: teacher.workloadRatio.clamp(0.0, 1.0),
                    minHeight: 8,
                    color: workloadColor,
                    backgroundColor: workloadColor.withOpacity(0.15),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${teacher.assignedWeeklyHours.toStringAsFixed(1)}h affectées / ${teacher.maxWeeklyHours.toStringAsFixed(1)}h statutaires (${(teacher.workloadRatio * 100).round()}%)',
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const Divider(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: _metricTile(
                        'Séances',
                        '${teacher.assignments.length}',
                        AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricTile(
                        'Classes',
                        '${teacher.distinctClasses.length}',
                        AppTheme.secondaryCyan,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricTile(
                        teacher.isOverloaded ? 'Heures sup.' : 'Marge libre',
                        teacher.isOverloaded
                            ? '+${teacher.overtimeHours.toStringAsFixed(1)}h'
                            : '${teacher.remainingCapacityHours.toStringAsFixed(1)}h',
                        teacher.isOverloaded
                            ? AppTheme.statusError
                            : AppTheme.statusActive,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Diagnostic rapide
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: diagColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    conflicts.isNotEmpty
                        ? Icons.warning_amber_rounded
                        : Icons.auto_awesome,
                    color: diagColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        diagTitle,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: diagColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(diagText, style: const TextStyle(fontSize: 12.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Spécialités
        if (teacher.specialites.isNotEmpty) ...[
          _buildSectionCard(
            title: 'Spécialités & Compétences',
            icon: Icons.psychology_outlined,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: teacher.specialites
                    .map((s) => Chip(
                          label: Text(s,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          visualDensity: VisualDensity.compact,
                          backgroundColor:
                              AppTheme.secondaryCyan.withOpacity(0.1),
                          side: BorderSide(
                              color: AppTheme.secondaryCyan.withOpacity(0.3)),
                        ))
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        _buildSectionCard(
          title: 'Coordonnées & Bureau',
          icon: Icons.contact_mail_outlined,
          children: [
            _buildDetailRow('Email institutionnel', teacher.email),
            _buildDetailRow('Téléphone', teacher.telephone),
            _buildDetailRow('Bureau', teacher.bureau, isBold: true),
            _buildDetailRow('Permanence étudiants', teacher.permanence),
          ],
        ),
        const SizedBox(height: 12),

        _buildSectionCard(
          title: 'Informations Administratives',
          icon: Icons.admin_panel_settings_outlined,
          children: [
            _buildDetailRow('ID Technique', teacher.id),
            _buildDetailRow('Grade académique', teacher.grade.label),
            _buildDetailRow('Type de contrat', teacher.contractType.label),
            _buildDetailRow('Département', teacher.departement, isBold: true),
            _buildDetailRow(
              'Date d\'embauche',
              '${teacher.dateEmbauche.day.toString().padLeft(2, '0')}/${teacher.dateEmbauche.month.toString().padLeft(2, '0')}/${teacher.dateEmbauche.year}',
            ),
            if (teacher.statusReason != null &&
                teacher.statusReason!.isNotEmpty)
              _buildDetailRow('Motif statut', teacher.statusReason!,
                  isBold: true),
            if (teacher.matriculeHistory.isNotEmpty)
              _buildDetailRow('Ancien(s) matricule(s)',
                  teacher.matriculeHistory.join(', ')),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // --- Onglet 2 : Charges & Cours ---

  Widget _buildAssignmentsTab(Teacher teacher) {
    final globalTeacherConflicts = _repo
        .detectAllConflicts()
        .where((c) => c.teacherId == teacher.id)
        .toList();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            if (globalTeacherConflicts.isNotEmpty) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.statusError.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: AppTheme.statusError.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppTheme.statusError, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${globalTeacherConflicts.length} conflit${globalTeacherConflicts.length > 1 ? 's' : ''} détecté${globalTeacherConflicts.length > 1 ? 's' : ''}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.statusError,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...globalTeacherConflicts.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '• ${c.type.label} : ${c.message}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (teacher.assignments.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Column(
                  children: [
                    Icon(Icons.event_note_outlined,
                        size: 56, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    const Text(
                      'Aucun cours affecté',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Appuyez sur "Affecter un cours" pour planifier une séance.',
                      style:
                          TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              )
            else
              ...teacher.assignments.map((a) {
                final roomClash = _repo.findRoomConflict(
                  day: a.day,
                  timeSlot: a.timeSlot,
                  room: a.room,
                  excludeAssignmentId: a.id,
                );
                final isUnavail =
                    teacher.availabilityFor(a.day, a.timeSlot) ==
                        AvailabilityState.indisponible;
                final hasIssue = roomClash != null || isUnavail;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: hasIssue
                          ? AppTheme.statusError.withOpacity(0.5)
                          : (Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.cardBorderDark
                              : AppTheme.cardBorder),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    leading: Container(
                      width: 48,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              a.sessionType.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            Text(
                              '${a.weeklyHours}h',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.secondaryCyan,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    title: Text(
                      '${a.subjectCode} • ${a.subjectName}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '${a.className} • ${a.day} ${a.timeSlot}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        Text(
                          'Salle : ${a.room} • ${a.semester}',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF64748B)),
                        ),
                        if (hasIssue) ...[
                          const SizedBox(height: 4),
                          Text(
                            roomClash != null
                                ? '⚠ Conflit de salle avec ${roomClash.className}'
                                : '⚠ Programmé sur créneau indisponible',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.statusError,
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.statusError, size: 20),
                      tooltip: 'Retirer ce cours',
                      onPressed: () => _repo.removeAssignment(teacher.id, a.id),
                    ),
                  ),
                );
              }),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'fab_add_course',
            backgroundColor: AppTheme.primaryBlue,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text(
              'Affecter un cours',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            onPressed: () => _showAddAssignmentDialog(teacher),
          ),
        ),
      ],
    );
  }

  // --- Onglet 3 : Grille interactive des disponibilités ---

  Widget _buildAvailabilityTab(Teacher teacher) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Grille interactive de disponibilités',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Touchez une case pour alterner : Disponible → Préféré → Indisponible. Les cours déjà planifiés s\'affichent automatiquement.',
                  style: TextStyle(fontSize: 12, color: subtitleColor),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _legendDot('Disponible', AppTheme.statusActive),
                    _legendDot('Préféré', AppTheme.secondaryCyan),
                    _legendDot('Indisponible', AppTheme.statusError),
                    _legendDot('Cours planifié', AppTheme.accentIndigo),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Tout disponible',
                          style: TextStyle(fontSize: 12)),
                      onPressed: () => _repo.setAllAvailabilities(
                        teacher.id,
                        AvailabilityState.disponible,
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.event_busy_outlined, size: 16),
                      label: const Text('Samedi off',
                          style: TextStyle(fontSize: 12)),
                      onPressed: () => _repo.setDayAvailability(
                        teacher.id,
                        'Samedi',
                        AvailabilityState.indisponible,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Table(
                defaultColumnWidth: const FixedColumnWidth(76),
                columnWidths: const {
                  0: FixedColumnWidth(84),
                },
                children: [
                  // En-tête jours
                  TableRow(
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(6),
                        child: Text(
                          'Créneau',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ...ScheduleConstants.dayShorts.map(
                        (d) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Center(
                            child: Text(
                              d,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  ...ScheduleConstants.timeSlots.map((slot) {
                    return TableRow(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 4),
                          child: Text(
                            slot,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: subtitleColor,
                            ),
                          ),
                        ),
                        ...ScheduleConstants.days.map((day) {
                          final state = teacher.availabilityFor(day, slot);
                          final courses = teacher.assignmentsAt(day, slot);
                          final hasConflict = courses.isNotEmpty &&
                              state == AvailabilityState.indisponible;

                          Color cellColor;
                          IconData cellIcon;
                          switch (state) {
                            case AvailabilityState.disponible:
                              cellColor = AppTheme.statusActive;
                              cellIcon = Icons.check_rounded;
                              break;
                            case AvailabilityState.prefere:
                              cellColor = AppTheme.secondaryCyan;
                              cellIcon = Icons.star_rounded;
                              break;
                            case AvailabilityState.indisponible:
                              cellColor = AppTheme.statusError;
                              cellIcon = Icons.block_rounded;
                              break;
                          }

                          return Padding(
                            padding: const EdgeInsets.all(3),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _repo.setAvailability(
                                teacher.id,
                                day,
                                slot,
                                state.next,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                height: 52,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: courses.isNotEmpty
                                      ? (hasConflict
                                          ? AppTheme.statusError
                                              .withOpacity(0.18)
                                          : AppTheme.accentIndigo
                                              .withOpacity(0.16))
                                      : cellColor.withOpacity(0.13),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: hasConflict
                                        ? AppTheme.statusError
                                        : (courses.isNotEmpty
                                            ? AppTheme.accentIndigo
                                            : cellColor.withOpacity(0.45)),
                                    width: hasConflict ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (courses.isNotEmpty) ...[
                                      Text(
                                        courses.first.className,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: hasConflict
                                              ? AppTheme.statusError
                                              : AppTheme.accentIndigo,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Icon(
                                        hasConflict
                                            ? Icons.warning_amber_rounded
                                            : Icons.class_rounded,
                                        size: 14,
                                        color: hasConflict
                                            ? AppTheme.statusError
                                            : AppTheme.accentIndigo,
                                      ),
                                    ] else
                                      Icon(
                                        cellIcon,
                                        size: 18,
                                        color: cellColor,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }

  // --- Onglet 4 : Documents ---

  Widget _buildDocumentsTab(Teacher teacher) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.upload_file),
              label: const Text('Téléverser un document enseignant'),
              onPressed: () => _showUploadDocumentDialog(teacher),
            ),
          ),
        ),
        Expanded(
          child: teacher.documents.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open_outlined,
                          size: 56, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      const Text(
                        'Aucun document déposé',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ajoutez un CV, diplôme, contrat ou arrêté de nomination.',
                        style:
                            TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: teacher.documents.length,
                  itemBuilder: (context, index) {
                    final doc = teacher.documents[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.accentIndigo.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.description_outlined,
                              color: AppTheme.accentIndigo, size: 24),
                        ),
                        title: Text(
                          doc.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              '${doc.fileName} • ${doc.category}',
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF64748B)),
                            ),
                            Text(
                              'Déposé le ${doc.uploadDate.day}/${doc.uploadDate.month}/${doc.uploadDate.year}',
                              style: const TextStyle(
                                  fontSize: 11, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (doc.isVerified)
                              const Icon(Icons.verified,
                                  color: Colors.teal, size: 20),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red, size: 20),
                              onPressed: () =>
                                  _confirmDeleteDocument(teacher, doc),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _metricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon,
                    size: 19, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
