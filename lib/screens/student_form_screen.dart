import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/student_model.dart';
import '../services/api_config.dart';
import '../services/student_repository.dart';
import '../theme/app_theme.dart';

class StudentFormScreen extends StatefulWidget {
  final Student? studentToEdit;

  const StudentFormScreen({super.key, this.studentToEdit});

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final StudentRepository _repo = StudentRepository();

  late TextEditingController _matriculeController;
  late TextEditingController _nomController;
  late TextEditingController _prenomController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _adresseController;
  late TextEditingController _suspensionReasonController;

  DateTime? _selectedDateNaissance;
  StudentType _selectedType = StudentType.initial;
  String? _selectedFiliere;
  String _selectedNiveau = 'Licence 3 (L3)';
  String? _selectedClasse;
  StudentStatus _selectedStatus = StudentStatus.en_cours;
  String _selectedGenre = 'M';
  Uint8List? _pickedAvatarBytes;
  String? _pickedAvatarName;

  bool get isEditing => widget.studentToEdit != null;

  @override
  void initState() {
    super.initState();
    final s = widget.studentToEdit;
    if (s != null) {
      _selectedType = s.studentType;
      _matriculeController = TextEditingController(text: s.matricule);
      _nomController = TextEditingController(text: s.nom);
      _prenomController = TextEditingController(text: s.prenom);
      _emailController = TextEditingController(text: s.email);
      _phoneController = TextEditingController(text: s.telephone);
      _adresseController = TextEditingController(text: s.adresse);
      _suspensionReasonController =
          TextEditingController(text: s.suspensionReason ?? '');
      _selectedDateNaissance = s.dateNaissance;
      _selectedFiliere = s.filiere;
      _selectedNiveau = s.niveau;
      _selectedClasse = s.classe;
      _selectedStatus = s.statut;
      _selectedGenre = s.genre;
    } else {
      _matriculeController = TextEditingController();
      _nomController = TextEditingController();
      _prenomController = TextEditingController();
      _emailController = TextEditingController();
      _phoneController = TextEditingController();
      _adresseController = TextEditingController();
      _suspensionReasonController = TextEditingController();
      _selectedDateNaissance = DateTime(2004, 1, 1);
      _selectedFiliere = null;
      _selectedClasse = null;
    }
  }

  @override
  void dispose() {
    _matriculeController.dispose();
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _adresseController.dispose();
    _suspensionReasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateNaissance ?? DateTime(2004, 1, 1),
      firstDate: DateTime(1970),
      lastDate: DateTime(now.year - 15),
      helpText: 'Date de naissance de l\'étudiant',
    );
    if (picked != null) {
      setState(() => _selectedDateNaissance = picked);
    }
  }

  void _refreshMatriculePreview() {
    if (!isEditing && _selectedFiliere != null) {
      _matriculeController.text = _repo.generateNextMatricule(
          _selectedType, _selectedFiliere!, _selectedGenre);
    }
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDateNaissance == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner la date de naissance.')),
      );
      return;
    }
    if (_selectedFiliere == null || _selectedFiliere!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez choisir une spécialité / filière.')),
      );
      return;
    }
    if (_selectedClasse == null || _selectedClasse!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez affecter une classe à l\'étudiant.')),
      );
      return;
    }

    final duration = _repo.getDurationForNiveau(_selectedNiveau);
    final newStudent = Student(
      id: isEditing
          ? widget.studentToEdit!.id
          : 'std_${DateTime.now().millisecondsSinceEpoch}',
      matricule: _matriculeController.text.trim().toUpperCase(),
      studentType: _selectedType,
      matriculeHistory:
          isEditing ? widget.studentToEdit!.matriculeHistory : [],
      nom: _nomController.text.trim(),
      prenom: _prenomController.text.trim(),
      dateNaissance: _selectedDateNaissance!,
      email: _emailController.text.trim(),
      telephone: _phoneController.text.trim(),
      filiere: _selectedFiliere!,
      niveau: _selectedNiveau,
      classe: _selectedClasse!,
      currentYear: isEditing ? widget.studentToEdit!.currentYear : 1,
      programDurationYears: duration,
      statut: _selectedStatus,
      suspensionReason: _selectedStatus == StudentStatus.suspendu
          ? _suspensionReasonController.text.trim()
          : null,
      isArchived: isEditing ? widget.studentToEdit!.isArchived : false,
      genre: _selectedGenre,
      adresse: _adresseController.text.trim().isEmpty
          ? 'Campus Universitaire'
          : _adresseController.text.trim(),
      avatarFileId: isEditing ? widget.studentToEdit!.avatarFileId : null,
      avatarUrl: isEditing ? widget.studentToEdit!.avatarUrl : null,
      avatarBytes: _pickedAvatarBytes ??
          (isEditing ? widget.studentToEdit!.avatarBytes : null),
      documents: isEditing ? widget.studentToEdit!.documents : [],
      historique: isEditing ? widget.studentToEdit!.historique : [],
    );

    try {
      if (isEditing) {
        await _repo.updateStudent(newStudent);
      } else {
        await _repo.addStudent(newStudent);
      }
      if (_pickedAvatarBytes != null && _pickedAvatarName != null) {
        await _repo.uploadAvatar(
            newStudent.id, _pickedAvatarBytes!, _pickedAvatarName!);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? 'Dossier étudiant mis à jour'
                  : 'Étudiant enregistré avec succès',
            ),
            backgroundColor: AppTheme.statusActive,
          ),
        );
        Navigator.pop(context);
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
    final availableClasses = _selectedFiliere != null
        ? _repo.getClassesForFiliere(_selectedFiliere!)
        : <String>[];
    if (_selectedClasse != null && !availableClasses.contains(_selectedClasse)) {
      _selectedClasse = availableClasses.isNotEmpty ? availableClasses.first : null;
    }
    final allowedNiveaux = _selectedType == StudentType.alternant
        ? _repo.availableNiveaux
            .where((n) => _repo.isAlternanceAllowedForNiveau(n))
            .toList()
        : _repo.availableNiveaux;
    if (!allowedNiveaux.contains(_selectedNiveau)) {
      _selectedNiveau = allowedNiveaux.first;
    }
    final typeChanged =
        isEditing && _selectedType != widget.studentToEdit!.studentType;

    // Règle CDC : "Diplômé" ne peut pas être saisi manuellement
    final allowedStatuses = [StudentStatus.en_cours, StudentStatus.suspendu];

    final bool alternanceAllowed =
        _repo.isAlternanceAllowedForNiveau(_selectedNiveau);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier le dossier' : 'Nouvel Étudiant'),
        actions: [
          TextButton.icon(
            onPressed: _saveStudent,
            icon: Icon(Icons.check, color: Theme.of(context).colorScheme.primary),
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
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: AppTheme.secondaryCyan.withOpacity(0.15),
                        backgroundImage: _pickedAvatarBytes != null
                            ? MemoryImage(_pickedAvatarBytes!)
                            : (isEditing &&
                                    widget.studentToEdit!.avatarFileId != null
                                ? NetworkImage(
                                    '${ApiConfig.baseUrl}/files/${widget.studentToEdit!.avatarFileId}')
                                : null) as ImageProvider?,
                        child: _pickedAvatarBytes == null &&
                                (!isEditing ||
                                    widget.studentToEdit!.avatarFileId == null)
                            ? const Icon(Icons.person_rounded,
                                size: 42, color: AppTheme.secondaryCyan)
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: InkWell(
                          onTap: () async {
                            final res = await FilePicker.platform.pickFiles(
                              type: FileType.image,
                              withData: true,
                            );
                            if (res != null &&
                                res.files.isNotEmpty &&
                                res.files.first.bytes != null) {
                              setState(() {
                                _pickedAvatarBytes = res.files.first.bytes;
                                _pickedAvatarName = res.files.first.name;
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppTheme.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt_rounded,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _pickedAvatarName ?? 'Photo de profil (optionnelle)',
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _buildSectionHeader('Type & Matricule (CDC)', Icons.badge_outlined),
            const SizedBox(height: 12),
            DropdownButtonFormField<StudentType>(
              initialValue: _selectedType,
              decoration: InputDecoration(
                labelText: 'Type d\'étudiant *',
                prefixIcon: const Icon(Icons.category_outlined),
                helperText: _selectedType == StudentType.alternant
                    ? 'Alternance : Mastère ou Cycle Ingénieur uniquement'
                    : 'Formation initiale : Licence, Mastère ou Cycle Ingénieur',
              ),
              items: StudentType.values
                  .map((t) => DropdownMenuItem(
                        value: t,
                        child: Text('${t.label} (${t == StudentType.alternant ? "ALT" : "INIT"})'),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedType = val;
                    if (val == StudentType.alternant &&
                        !_repo.isAlternanceAllowedForNiveau(_selectedNiveau)) {
                      _selectedNiveau = 'Mastère 1 (M1)';
                    }
                    _refreshMatriculePreview();
                  });
                }
              },
            ),
            if (typeChanged) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.statusSuspended.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.statusSuspended.withOpacity(0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: AppTheme.statusSuspended),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Le changement de type générera automatiquement un nouveau matricule et conservera l\'ancien dans l\'historique.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _matriculeController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Matricule (PARCOURS_SPÉCIALITÉ_GENRE_ID)',
                      hintText: 'Généré après choix de la spécialité',
                      helperText: 'Généré uniquement après choix de la spécialité',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedGenre,
                    decoration: const InputDecoration(labelText: 'Genre'),
                    items: const [
                      DropdownMenuItem(value: 'M', child: Text('Homme')),
                      DropdownMenuItem(value: 'F', child: Text('Femme')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedGenre = val;
                          _refreshMatriculePreview();
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            _buildSectionHeader('Identité de l\'étudiant', Icons.person_outline),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _prenomController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Prénom *'),
                    validator: (val) =>
                        val == null || val.trim().isEmpty ? 'Prénom requis' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _nomController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(labelText: 'Nom *'),
                    validator: (val) =>
                        val == null || val.trim().isEmpty ? 'Nom requis' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date de naissance *',
                  suffixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(
                  _selectedDateNaissance != null
                      ? '${_selectedDateNaissance!.day.toString().padLeft(2, '0')}/${_selectedDateNaissance!.month.toString().padLeft(2, '0')}/${_selectedDateNaissance!.year}'
                      : 'Sélectionner la date',
                ),
              ),
            ),
            const SizedBox(height: 24),

            _buildSectionHeader('Affectation pédagogique', Icons.school_outlined),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedFiliere,
              isExpanded: true,
              hint: const Text('Choisir une spécialité...'),
              decoration: const InputDecoration(labelText: 'Spécialité / Filière *'),
              items: _repo.availableFilieres
                  .map((f) => DropdownMenuItem(
                      value: f, child: Text(f, overflow: TextOverflow.ellipsis)))
                  .toList(),
              validator: (val) =>
                  val == null || val.isEmpty ? 'Spécialité requise' : null,
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedFiliere = val;
                    final list = _repo.getClassesForFiliere(val);
                    _selectedClasse = list.isNotEmpty ? list.first : null;
                    _refreshMatriculePreview();
                  });
                }
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('niveau_$_selectedType'),
                    initialValue: _selectedNiveau,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Niveau *'),
                    items: allowedNiveaux
                        .map((n) => DropdownMenuItem(
                            value: n,
                            child: Text(n, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedNiveau = val;
                          _refreshMatriculePreview();
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedClasse,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Classe / Groupe *'),
                    items: availableClasses
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedClasse = val);
                    },
                    validator: (val) => val == null ? 'Classe requise' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (isEditing && _selectedStatus == StudentStatus.diplome)
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Statut administratif',
                  helperText: 'Calculé automatiquement (non modifiable manuellement)',
                ),
                child: const Text(
                  'Diplômé (calculé automatiquement)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              )
            else
              DropdownButtonFormField<StudentStatus>(
                initialValue: allowedStatuses.contains(_selectedStatus)
                    ? _selectedStatus
                    : StudentStatus.en_cours,
                decoration: const InputDecoration(
                  labelText: 'Statut administratif *',
                  helperText: 'Le statut "Diplômé" est calculé automatiquement',
                ),
                items: allowedStatuses
                    .map((s) =>
                        DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedStatus = val);
                },
              ),
            if (_selectedStatus == StudentStatus.suspendu) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _suspensionReasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Cause de suspension *',
                  hintText: 'Ex: Congé médical, défaut de paiement, décision disciplinaire...',
                  prefixIcon: Icon(Icons.warning_amber_rounded),
                ),
                validator: (val) {
                  if (_selectedStatus == StudentStatus.suspendu &&
                      (val == null || val.trim().isEmpty)) {
                    return 'La cause de suspension est obligatoire';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 24),

            _buildSectionHeader('Coordonnées & Contact', Icons.email_outlined),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email institutionnel *',
                hintText: 'prenom.nom@unimanager.edu',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Email requis';
                final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!emailRegex.hasMatch(val.trim())) return 'Format email invalide';
                if (!_repo.isEmailAvailable(val.trim(),
                    excludeStudentId: widget.studentToEdit?.id,
                    status: _selectedStatus)) {
                  return 'Cet email est déjà utilisé par un compte actif';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Téléphone *',
                hintText: '+212 6 XX XX XX XX',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (val) =>
                  val == null || val.trim().isEmpty ? 'Téléphone requis' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _adresseController,
              decoration: const InputDecoration(
                labelText: 'Adresse de résidence',
                hintText: 'Ex: Cité Universitaire, Bloc B',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 32),

            ElevatedButton(
              onPressed: _saveStudent,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(
                isEditing
                    ? 'Enregistrer les modifications'
                    : 'Créer le dossier étudiant',
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
