import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/teacher_model.dart';
import '../services/api_config.dart';
import '../services/teacher_repository.dart';
import '../theme/app_theme.dart';

class TeacherFormScreen extends StatefulWidget {
  final Teacher? teacherToEdit;

  const TeacherFormScreen({super.key, this.teacherToEdit});

  @override
  State<TeacherFormScreen> createState() => _TeacherFormScreenState();
}

class _TeacherFormScreenState extends State<TeacherFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TeacherRepository _repo = TeacherRepository();

  late TextEditingController _matriculeController;
  late TextEditingController _nomController;
  late TextEditingController _prenomController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _bureauController;
  late TextEditingController _permanenceController;
  late TextEditingController _maxHoursController;
  late TextEditingController _statusReasonController;

  DateTime? _selectedDateNaissance;
  DateTime? _selectedDateEmbauche;
  String _selectedGenre = 'M';
  String? _selectedDepartement;
  TeacherGrade _selectedGrade = TeacherGrade.maitre_assistant;
  TeacherContractType _selectedContractType = TeacherContractType.permanent;
  TeacherStatus _selectedStatus = TeacherStatus.actif;
  final Set<String> _selectedSpecialites = {};
  Uint8List? _pickedAvatarBytes;
  String? _pickedAvatarName;

  bool get isEditing => widget.teacherToEdit != null;

  @override
  void initState() {
    super.initState();
    final t = widget.teacherToEdit;
    if (t != null) {
      _matriculeController = TextEditingController(text: t.matricule);
      _nomController = TextEditingController(text: t.nom);
      _prenomController = TextEditingController(text: t.prenom);
      _emailController = TextEditingController(text: t.email);
      _phoneController = TextEditingController(text: t.telephone);
      _bureauController = TextEditingController(text: t.bureau);
      _permanenceController = TextEditingController(text: t.permanence);
      _maxHoursController =
          TextEditingController(text: t.maxWeeklyHours.toStringAsFixed(1));
      _statusReasonController =
          TextEditingController(text: t.statusReason ?? '');
      _selectedDateNaissance = t.dateNaissance;
      _selectedDateEmbauche = t.dateEmbauche;
      _selectedGenre = t.genre;
      _selectedDepartement = t.departement;
      _selectedGrade = t.grade;
      _selectedContractType = t.contractType;
      _selectedStatus = t.statut;
      _selectedSpecialites.addAll(t.specialites);
    } else {
      _matriculeController = TextEditingController();
      _nomController = TextEditingController();
      _prenomController = TextEditingController();
      _emailController = TextEditingController();
      _phoneController = TextEditingController();
      _bureauController = TextEditingController(text: 'Bât. A - Bureau ');
      _permanenceController = TextEditingController(text: 'Mar 10:00 - 12:00');
      _maxHoursController = TextEditingController(
          text: _selectedGrade.defaultMaxWeeklyHours.toStringAsFixed(1));
      _statusReasonController = TextEditingController();
      _selectedDateNaissance = DateTime(1986, 1, 1);
      _selectedDateEmbauche = DateTime.now();
      _selectedDepartement = _repo.availableDepartements.first;
      _refreshMatriculePreview();
    }
  }

  @override
  void dispose() {
    _matriculeController.dispose();
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bureauController.dispose();
    _permanenceController.dispose();
    _maxHoursController.dispose();
    _statusReasonController.dispose();
    super.dispose();
  }

  void _refreshMatriculePreview() {
    if (!isEditing && _selectedDepartement != null) {
      _matriculeController.text = _repo.generateNextMatricule(
        _selectedDepartement!,
        _selectedContractType,
      );
    }
  }

  Future<void> _pickDate({required bool isBirthDate}) async {
    final now = DateTime.now();
    final initial = isBirthDate
        ? (_selectedDateNaissance ?? DateTime(1985, 1, 1))
        : (_selectedDateEmbauche ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: isBirthDate ? DateTime(now.year - 20) : DateTime(now.year + 1),
      helpText: isBirthDate
          ? 'Date de naissance de l\'enseignant'
          : 'Date d\'embauche',
    );
    if (picked != null) {
      setState(() {
        if (isBirthDate) {
          _selectedDateNaissance = picked;
        } else {
          _selectedDateEmbauche = picked;
        }
      });
    }
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'Sélectionner';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Future<void> _saveTeacher() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDepartement == null || _selectedDepartement!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez choisir un département.')),
      );
      return;
    }

    final maxHours =
        double.tryParse(_maxHoursController.text.replaceAll(',', '.')) ??
            _selectedGrade.defaultMaxWeeklyHours;

    final teacher = Teacher(
      id: isEditing
          ? widget.teacherToEdit!.id
          : 'tch_${DateTime.now().millisecondsSinceEpoch}',
      matricule: _matriculeController.text.trim().toUpperCase(),
      matriculeHistory:
          isEditing ? widget.teacherToEdit!.matriculeHistory : [],
      nom: _nomController.text.trim(),
      prenom: _prenomController.text.trim(),
      genre: _selectedGenre,
      dateNaissance: _selectedDateNaissance ?? DateTime(1986, 1, 1),
      dateEmbauche: _selectedDateEmbauche ?? DateTime.now(),
      email: _emailController.text.trim(),
      telephone: _phoneController.text.trim(),
      departement: _selectedDepartement!,
      grade: _selectedGrade,
      contractType: _selectedContractType,
      statut: _selectedStatus,
      statusReason: _selectedStatus == TeacherStatus.actif
          ? null
          : _statusReasonController.text.trim(),
      specialites: _selectedSpecialites.toList(),
      bureau: _bureauController.text.trim().isEmpty
          ? 'Bât. A - Bureau 101'
          : _bureauController.text.trim(),
      permanence: _permanenceController.text.trim().isEmpty
          ? 'Sur rendez-vous'
          : _permanenceController.text.trim(),
      maxWeeklyHours: maxHours,
      isArchived: isEditing ? widget.teacherToEdit!.isArchived : false,
      avatarFileId: isEditing ? widget.teacherToEdit!.avatarFileId : null,
      avatarUrl: isEditing ? widget.teacherToEdit!.avatarUrl : null,
      avatarBytes: _pickedAvatarBytes ??
          (isEditing ? widget.teacherToEdit!.avatarBytes : null),
      availabilities:
          isEditing ? widget.teacherToEdit!.availabilities : const {},
      assignments: isEditing ? widget.teacherToEdit!.assignments : const [],
      documents: isEditing ? widget.teacherToEdit!.documents : const [],
    );

    try {
      if (isEditing) {
        await _repo.updateTeacher(teacher);
      } else {
        await _repo.addTeacher(teacher);
      }
      if (_pickedAvatarBytes != null && _pickedAvatarName != null) {
        await _repo.uploadAvatar(
          teacher.id,
          _pickedAvatarBytes!,
          _pickedAvatarName!,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing
                ? 'Fiche enseignant mise à jour'
                : 'Enseignant enregistré avec succès'),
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
    final contractChanged = isEditing &&
        (_selectedContractType != widget.teacherToEdit!.contractType ||
            _selectedDepartement != widget.teacherToEdit!.departement);

    return Scaffold(
      appBar: AppBar(
        title:
            Text(isEditing ? 'Modifier la fiche' : 'Nouvel Enseignant'),
        actions: [
          TextButton.icon(
            onPressed: _saveTeacher,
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
            // Avatar picker
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor:
                            AppTheme.accentIndigo.withOpacity(0.14),
                        backgroundImage: _pickedAvatarBytes != null
                            ? MemoryImage(_pickedAvatarBytes!)
                            : (isEditing &&
                                    widget.teacherToEdit!.avatarFileId != null
                                ? NetworkImage(
                                    '${ApiConfig.baseUrl}/files/${widget.teacherToEdit!.avatarFileId}')
                                : null) as ImageProvider?,
                        child: _pickedAvatarBytes == null &&
                                (!isEditing ||
                                    widget.teacherToEdit!.avatarFileId == null)
                            ? const Icon(Icons.badge_rounded,
                                size: 42, color: AppTheme.accentIndigo)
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
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _buildSectionHeader('Contrat & Matricule', Icons.badge_outlined),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<TeacherContractType>(
                    initialValue: _selectedContractType,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Type de contrat *'),
                    items: TeacherContractType.values
                        .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text('${c.label} (${c.shortCode})'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedContractType = val;
                          _refreshMatriculePreview();
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _matriculeController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Matricule auto',
                      helperText: 'ENS_DEPT_TYPE_ID',
                    ),
                  ),
                ),
              ],
            ),
            if (contractChanged) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.statusSuspended.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppTheme.statusSuspended.withOpacity(0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 18, color: AppTheme.statusSuspended),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Le changement de département ou de contrat générera un nouveau matricule en conservant l\'ancien dans l\'historique.',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),

            _buildSectionHeader(
                'Identité de l\'enseignant', Icons.person_outline),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _prenomController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Prénom *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Prénom requis' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _nomController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nom *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Nom requis' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedGenre,
                    decoration: const InputDecoration(labelText: 'Genre'),
                    items: const [
                      DropdownMenuItem(value: 'M', child: Text('Homme')),
                      DropdownMenuItem(value: 'F', child: Text('Femme')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGenre = val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isBirthDate: true),
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Naissance',
                        suffixIcon: Icon(Icons.cake_outlined, size: 18),
                      ),
                      child: Text(_formatDate(_selectedDateNaissance)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => _pickDate(isBirthDate: false),
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date d\'embauche',
                  suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                ),
                child: Text(_formatDate(_selectedDateEmbauche)),
              ),
            ),
            const SizedBox(height: 22),

            _buildSectionHeader(
                'Affectation académique', Icons.school_outlined),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedDepartement,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Département *'),
              items: _repo.availableDepartements
                  .map((d) => DropdownMenuItem(
                        value: d,
                        child: Text(d, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedDepartement = val;
                    _refreshMatriculePreview();
                  });
                }
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<TeacherGrade>(
                    initialValue: _selectedGrade,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Grade académique *'),
                    items: TeacherGrade.values
                        .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text(g.label,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedGrade = val;
                          if (!isEditing) {
                            _maxHoursController.text =
                                val.defaultMaxWeeklyHours.toStringAsFixed(1);
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _maxHoursController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Max h/sem *',
                    ),
                    validator: (v) {
                      final parsed =
                          double.tryParse((v ?? '').replaceAll(',', '.'));
                      if (parsed == null || parsed <= 0) {
                        return 'Val. invalide';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<TeacherStatus>(
              initialValue: _selectedStatus,
              decoration:
                  const InputDecoration(labelText: 'Statut administratif *'),
              items: TeacherStatus.values
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.label),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedStatus = val);
              },
            ),
            if (_selectedStatus != TeacherStatus.actif) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _statusReasonController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Motif (${_selectedStatus.label}) *',
                  hintText:
                      'Ex: Congé sabbatique, congé maladie, fin de contrat...',
                  prefixIcon: const Icon(Icons.warning_amber_rounded),
                ),
                validator: (v) {
                  if (_selectedStatus != TeacherStatus.actif &&
                      (v == null || v.trim().isEmpty)) {
                    return 'Motif obligatoire pour ce statut';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Spécialités & Compétences',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _repo.availableSpecialites.map((spec) {
                final selected = _selectedSpecialites.contains(spec);
                return FilterChip(
                  label: Text(spec, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  selectedColor: AppTheme.secondaryCyan.withOpacity(0.18),
                  checkmarkColor: AppTheme.secondaryCyan,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedSpecialites.add(spec);
                      } else {
                        _selectedSpecialites.remove(spec);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            _buildSectionHeader(
                'Coordonnées & Bureau', Icons.contact_mail_outlined),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email institutionnel *',
                hintText: 'prenom.nom@unimanager.edu',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Email requis';
                final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!emailRegex.hasMatch(v.trim())) {
                  return 'Format email invalide';
                }
                if (!_repo.isEmailAvailable(
                  v.trim(),
                  excludeTeacherId: widget.teacherToEdit?.id,
                  status: _selectedStatus,
                )) {
                  return 'Cet email est déjà utilisé par un enseignant actif';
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
                hintText: '+216 XX XXX XXX',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Téléphone requis' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _bureauController,
                    decoration: const InputDecoration(
                      labelText: 'Bureau / Bâtiment',
                      prefixIcon: Icon(Icons.meeting_room_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _permanenceController,
                    decoration: const InputDecoration(
                      labelText: 'Permanence',
                      prefixIcon: Icon(Icons.access_time_outlined),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: _saveTeacher,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(
                isEditing
                    ? 'Enregistrer les modifications'
                    : 'Créer la fiche enseignant',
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
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
