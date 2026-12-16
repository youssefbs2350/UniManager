import 'package:flutter/material.dart';
import '../../models/course_schedule_models.dart';
import '../../services/course_schedule_repository.dart';
import '../../services/student_repository.dart';
import '../../theme/app_theme.dart';

class SubjectFormScreen extends StatefulWidget {
  final SubjectModel? subjectToEdit;

  const SubjectFormScreen({super.key, this.subjectToEdit});

  @override
  State<SubjectFormScreen> createState() => _SubjectFormScreenState();
}

class _SubjectFormScreenState extends State<SubjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final CourseScheduleRepository _repo = CourseScheduleRepository();
  final StudentRepository _studentRepo = StudentRepository();

  late TextEditingController _codeCtrl;
  late TextEditingController _libelleCtrl;
  late TextEditingController _volumeCtrl;
  late TextEditingController _coeffCtrl;
  late TextEditingController _descCtrl;

  String? _selectedFiliere;
  String _selectedNiveau = 'Licence 3 (L3)';
  String _selectedSemestre = 'S1';

  bool get isEditing => widget.subjectToEdit != null;

  @override
  void initState() {
    super.initState();
    final s = widget.subjectToEdit;
    _codeCtrl = TextEditingController(text: s?.code ?? '');
    _libelleCtrl = TextEditingController(text: s?.libelle ?? '');
    _volumeCtrl = TextEditingController(
        text: s != null ? s.volumeHoraire.toStringAsFixed(0) : '30');
    _coeffCtrl = TextEditingController(
        text: s != null ? s.coefficient.toString() : '2.0');
    _descCtrl = TextEditingController(text: s?.description ?? '');
    _selectedFiliere = s?.filiere ?? _studentRepo.availableFilieres.first;
    _selectedNiveau = s?.niveau ?? 'Licence 3 (L3)';
    _selectedSemestre = s?.semestre ?? 'S1';
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _libelleCtrl.dispose();
    _volumeCtrl.dispose();
    _coeffCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final vol = double.tryParse(_volumeCtrl.text.replaceAll(',', '.')) ?? 0;
    final coeff = double.tryParse(_coeffCtrl.text.replaceAll(',', '.')) ?? 0;

    final model = SubjectModel(
      id: isEditing
          ? widget.subjectToEdit!.id
          : 'sub_${DateTime.now().millisecondsSinceEpoch}',
      code: _codeCtrl.text.trim().toUpperCase(),
      libelle: _libelleCtrl.text.trim(),
      volumeHoraire: vol,
      coefficient: coeff,
      filiere: _selectedFiliere ?? 'Génie Logiciel',
      niveau: _selectedNiveau,
      semestre: _selectedSemestre,
      description: _descCtrl.text.trim(),
    );

    try {
      if (isEditing) {
        await _repo.updateSubject(model);
      } else {
        await _repo.addSubject(model);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing
                ? 'Matière mise à jour'
                : 'Matière créée avec succès'),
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
    final filieres = _studentRepo.availableFilieres;
    final niveaux = _studentRepo.availableNiveaux;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier la matière' : 'Nouvelle Matière'),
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
            TextFormField(
              controller: _codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Code matière *',
                hintText: 'Ex: GL301',
                prefixIcon: Icon(Icons.qr_code_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Le code est obligatoire'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _libelleCtrl,
              decoration: const InputDecoration(
                labelText: 'Libellé de la matière *',
                hintText: 'Ex: Architecture Microservices',
                prefixIcon: Icon(Icons.menu_book_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Le libellé est obligatoire'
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
                      if (val == null || val <= 0) {
                        return 'Volume > 0 requis';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _coeffCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Coefficient *',
                      prefixIcon: Icon(Icons.calculate_outlined),
                    ),
                    validator: (v) {
                      final val =
                          double.tryParse((v ?? '').replaceAll(',', '.'));
                      if (val == null || val <= 0) {
                        return 'Coeff > 0 requis';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: filieres.contains(_selectedFiliere)
                  ? _selectedFiliere
                  : filieres.first,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filière *',
                prefixIcon: Icon(Icons.account_tree_outlined),
              ),
              items: filieres
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedFiliere = val),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: niveaux.contains(_selectedNiveau)
                        ? _selectedNiveau
                        : niveaux.first,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Niveau',
                      prefixIcon: Icon(Icons.layers_outlined),
                    ),
                    items: niveaux
                        .map((n) => DropdownMenuItem(
                            value: n,
                            child: Text(n, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedNiveau = val);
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
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description / Programme (optionnel)',
                prefixIcon: Icon(Icons.description_outlined),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_rounded),
              label: Text(isEditing ? 'Mettre à jour' : 'Créer la matière'),
            ),
          ],
        ),
      ),
    );
  }
}
