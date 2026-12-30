import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../theme/app_theme.dart';

class CourseFormScreen extends StatefulWidget {
  final CourseModel? courseToEdit;

  const CourseFormScreen({super.key, this.courseToEdit});

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final CourseScheduleRepository _repo = CourseScheduleRepository();

  String? _selectedSubjectId;
  String? _selectedClasse;
  String _selectedGroupe = 'Classe entière';
  late TextEditingController _teacherCtrl;
  late TextEditingController _volumeCtrl;
  String _selectedSemestre = 'S1';
  CourseStatus _selectedStatus = CourseStatus.en_cours;

  bool get isEditing => widget.courseToEdit != null;

  @override
  void initState() {
    super.initState();
    final c = widget.courseToEdit;
    _selectedSubjectId = c?.matiereId ??
        (_repo.subjects.isNotEmpty ? _repo.subjects.first.id : null);
    _selectedClasse = c?.classe ??
        (_repo.availableClasses.isNotEmpty
            ? _repo.availableClasses.first
            : null);
    _selectedGroupe = c?.groupe ?? 'Classe entière';
    _teacherCtrl = TextEditingController(
      text: c?.enseignantNom ??
          (_repo.availableTeachers.isNotEmpty
              ? _repo.availableTeachers.first
              : ''),
    );
    final subject =
        _selectedSubjectId != null ? _repo.getSubjectById(_selectedSubjectId!) : null;
    _volumeCtrl = TextEditingController(
      text: c != null
          ? c.volumeHorairePrevu.toStringAsFixed(0)
          : (subject?.volumeHoraire.toStringAsFixed(0) ?? '30'),
    );
    _selectedSemestre = c?.semestre ?? subject?.semestre ?? 'S1';
    _selectedStatus = c?.statut ?? CourseStatus.en_cours;
  }

  @override
  void dispose() {
    _teacherCtrl.dispose();
    _volumeCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSubjectId == null || _selectedClasse == null) return;
    final subject = _repo.getSubjectById(_selectedSubjectId!);
    final vol = double.tryParse(_volumeCtrl.text.replaceAll(',', '.')) ?? 30;

    final model = CourseModel(
      id: isEditing
          ? widget.courseToEdit!.id
          : 'crs_${DateTime.now().millisecondsSinceEpoch}',
      matiereId: _selectedSubjectId!,
      matiereCode: subject?.code ?? '',
      matiereLibelle: subject?.libelle ?? '',
      classe: _selectedClasse!,
      groupe: _selectedGroupe,
      enseignantNom: _teacherCtrl.text.trim(),
      filiere: subject?.filiere ?? '',
      semestre: _selectedSemestre,
      volumeHorairePrevu: vol,
      statut: _selectedStatus,
    );

    try {
      if (isEditing) {
        await _repo.updateCourse(model);
      } else {
        await _repo.addCourse(model);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing
                ? 'Cours mis à jour'
                : 'Association cours enregistrée'),
            backgroundColor: AppTheme.statusActive,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.statusError,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = _repo.subjects;
    final classes = _repo.availableClasses;
    final groups = _repo.availableGroups;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier le cours' : 'Nouveau Cours / Affectation'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon:
                Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
            label: Text(
              'Enregistrer',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: subjects.any((s) => s.id == _selectedSubjectId)
                  ? _selectedSubjectId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Matière *',
                prefixIcon: Icon(Icons.menu_book_rounded),
              ),
              items: subjects
                  .map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text('[${s.code}] ${s.libelle}',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (val) {
                setState(() {
                  _selectedSubjectId = val;
                  if (!isEditing && val != null) {
                    final sub = _repo.getSubjectById(val);
                    if (sub != null) {
                      _volumeCtrl.text = sub.volumeHoraire.toStringAsFixed(0);
                      _selectedSemestre = sub.semestre;
                    }
                  }
                });
              },
              validator: (v) => v == null ? 'Matière obligatoire' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: classes.contains(_selectedClasse)
                        ? _selectedClasse
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Classe *',
                      prefixIcon: Icon(Icons.class_outlined),
                    ),
                    items: classes
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedClasse = val),
                    validator: (v) => v == null ? 'Classe requise' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: groups.contains(_selectedGroupe)
                        ? _selectedGroupe
                        : groups.first,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Groupe *',
                      prefixIcon: Icon(Icons.groups_outlined),
                    ),
                    items: groups
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGroupe = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _teacherCtrl,
              decoration: InputDecoration(
                labelText: 'Enseignant responsable *',
                prefixIcon: const Icon(Icons.person_outline),
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down),
                  onSelected: (val) => setState(() => _teacherCtrl.text = val),
                  itemBuilder: (_) => _repo.availableTeachers
                      .map((t) => PopupMenuItem(value: t, child: Text(t)))
                      .toList(),
                ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'L\'enseignant est obligatoire'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _volumeCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Volume horaire (h) *',
                      prefixIcon: Icon(Icons.timer_outlined),
                    ),
                    validator: (v) {
                      final val =
                          double.tryParse((v ?? '').replaceAll(',', '.'));
                      if (val == null || val <= 0) return 'Volume > 0 requis';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSemestre,
                    decoration: const InputDecoration(
                      labelText: 'Semestre',
                      prefixIcon: Icon(Icons.date_range_outlined),
                    ),
                    items: ['S1', 'S2', 'S3', 'S4']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedSemestre = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<CourseStatus>(
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Statut du cours',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: CourseStatus.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedStatus = val);
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_rounded),
              label: Text(
                  isEditing ? 'Mettre à jour le cours' : 'Associer le cours'),
            ),
          ],
        ),
      ),
    );
  }
}
