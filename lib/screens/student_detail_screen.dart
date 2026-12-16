import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/student_model.dart';
import '../services/student_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_chips.dart';
import '../widgets/student_avatar.dart';
import 'student_form_screen.dart';

class StudentDetailScreen extends StatefulWidget {
  final String studentId;

  const StudentDetailScreen({super.key, required this.studentId});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StudentRepository _repo = StudentRepository();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showChangeStatusDialog(Student student) {
    // Règle CDC : "Diplômé" ne peut pas être saisi manuellement. Seul En cours / Suspendu.
    final allowedStatuses = [StudentStatus.en_cours, StudentStatus.suspendu];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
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
                const SizedBox(height: 8),
                const Text(
                  'Seuls les statuts "En cours" et "Suspendu" peuvent être saisis manuellement. Le statut "Diplômé" est calculé automatiquement selon les résultats annuels.',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                ),
                const SizedBox(height: 16),
                ...allowedStatuses.map((status) {
                  final isCurrent = student.statut == status;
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
                      leading: StatusBadge(status: status, isCompact: true),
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
                        if (status == StudentStatus.suspendu) {
                          nav.pop();
                          reason = await _askSuspensionReasonDialog(
                              student.suspensionReason);
                          if (reason == null || reason.trim().isEmpty) return;
                        } else {
                          nav.pop();
                        }
                        try {
                          await _repo.updateStatus(student.id, status,
                              suspensionReason: reason);
                          if (mounted) setState(() {});
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Statut mis à jour : ${status.label}'),
                              backgroundColor: AppTheme.statusActive,
                            ),
                          );
                        } catch (e) {
                          messenger.showSnackBar(
                            SnackBar(
                              content:
                                  Text(e.toString().replaceAll('Exception: ', '')),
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
        );
      },
    );
  }

  Future<String?> _askSuspensionReasonDialog(String? currentReason) {
    final controller = TextEditingController(text: currentReason ?? '');
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cause de suspension'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Motif obligatoire *',
            hintText: 'Ex: Congé médical, dossier incomplet, décision conseil...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.statusSuspended),
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(ctx, controller.text.trim());
            },
            child: const Text('Confirmer la suspension'),
          ),
        ],
      ),
    );
  }

  void _showSimulateResultDialog(Student student) {
    final avgController = TextEditingController(text: '14.50');
    final rankController = TextEditingController(text: '5');
    AnnualResult result = AnnualResult.admis;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Résultat annuel (Module 4)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'La validation du relevé annuel recalcule automatiquement l\'année en cours et le statut (En cours / Diplômé).',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AnnualResult>(
                initialValue: result,
                decoration: const InputDecoration(labelText: 'Décision annuelle'),
                items: [AnnualResult.admis, AnnualResult.redoublant]
                    .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => result = val);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: avgController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Moyenne /20'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: rankController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Classement'),
                    ),
                  ),
                ],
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
                final avg = double.tryParse(avgController.text) ?? 12.0;
                final rank = int.tryParse(rankController.text) ?? 10;
                final clampedAvg = avg.clamp(0.0, 20.0);
                final record = AcademicYearRecord(
                  academicYear: '2025-2026',
                  yearNumber: student.currentYear,
                  level: student.niveau,
                  className: student.classe,
                  average: clampedAvg,
                  rank: rank,
                  totalStudents: 35,
                  annualResult: result,
                  mention: clampedAvg >= 16
                      ? 'Très Bien'
                      : (clampedAvg >= 14
                          ? 'Bien'
                          : (clampedAvg >= 12 ? 'Assez Bien' : 'Insuffisant')),
                  decision: result == AnnualResult.admis
                      ? (student.currentYear >= student.programDurationYears
                          ? 'Diplômé'
                          : 'Admis année suivante')
                      : 'Redoublant',
                  grades: [
                    SubjectGrade(
                      subjectCode: 'UE-${student.currentYear}01',
                      subjectName: 'Unité Fondamentale',
                      coefficient: 3,
                      grade: clampedAvg,
                    ),
                    SubjectGrade(
                      subjectCode: 'UE-${student.currentYear}02',
                      subjectName: 'Projet & Pratique',
                      coefficient: 2,
                      grade: clampedAvg,
                    ),
                  ],
                );

                final nav = Navigator.of(ctx);
                final messenger = ScaffoldMessenger.of(context);
                await _repo.applyAnnualResult(student.id, record);
                nav.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Relevé validé : parcours et statut recalculés !'),
                    backgroundColor: AppTheme.statusActive,
                  ),
                );
              },
              child: const Text('Valider & Recalculer'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(Student student) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text(
          'Voulez-vous supprimer définitivement le dossier de ${student.nomComplet} (${student.matricule}) ? Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.statusError),
            onPressed: () async {
              final dialogNav = Navigator.of(ctx);
              final rootNav = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              await _repo.deleteStudent(student.id);
              dialogNav.pop();
              rootNav.pop();
              messenger.showSnackBar(
                const SnackBar(
                    content: Text('Dossier étudiant supprimé avec succès')),
              );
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
        final student = _repo.getById(widget.studentId);
        if (student == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Dossier introuvable')),
            body: const Center(
                child: Text('L\'étudiant recherché n\'existe plus.')),
          );
        }

        return Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  expandedHeight: 295,
                  pinned: true,
                  title: innerBoxIsScrolled ? Text(student.nomComplet) : null,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Modifier le dossier',
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                StudentFormScreen(studentToEdit: student),
                          ),
                        );
                        setState(() {});
                      },
                    ),
                    PopupMenuButton<String>(
                      onSelected: (val) async {
                        if (val == 'photo') {
                          await _pickAndUploadAvatar(student);
                        } else if (val == 'status') {
                          _showChangeStatusDialog(student);
                        } else if (val == 'archive') {
                          final messenger = ScaffoldMessenger.of(context);
                          final wasArchived = student.isArchived;
                          await _repo.toggleArchive(
                              student.id, !wasArchived);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(wasArchived
                                  ? 'Dossier restauré des archives'
                                  : 'Dossier archivé'),
                            ),
                          );
                        } else if (val == 'delete') {
                          _confirmDelete(student);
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
                                child: Text('Changer la photo de profil',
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
                                child: Text(
                                    'Changer le statut (En cours / Suspendu)',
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
                                student.isArchived
                                    ? Icons.unarchive_outlined
                                    : Icons.archive_outlined,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                    student.isArchived
                                        ? 'Restaurer des archives'
                                        : 'Archiver le dossier',
                                    overflow: TextOverflow.ellipsis),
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
                                child: Text('Supprimer le dossier',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: Colors.red)),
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
                          padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 40,
                                    backgroundColor: Colors.white,
                                    child: StudentAvatar(
                                      student: student,
                                      radius: 37,
                                      fontSize: 26,
                                      textColor: AppTheme.primaryBlue,
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: InkWell(
                                      onTap: () => _pickAndUploadAvatar(student),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: const BoxDecoration(
                                          color: AppTheme.secondaryCyan,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                student.nomComplet,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  InkWell(
                                    onTap: () {
                                      Clipboard.setData(
                                          ClipboardData(text: student.matricule));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Matricule copié dans le presse-papier'),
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
                                            student.matricule,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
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
                                  StatusBadge(
                                      status: student.statut, isCompact: true),
                                  StudentTypeBadge(
                                      studentType: student.studentType),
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
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white60,
                    indicatorColor: AppTheme.secondaryCyan,
                    indicatorWeight: 3,
                    tabs: const [
                      Tab(text: 'Informations'),
                      Tab(text: 'Parcours & Notes'),
                      Tab(text: 'Documents'),
                    ],
                  ),
                ),
              ];
            },
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildInfoTab(student),
                _buildHistoryTab(student),
                _buildDocumentsTab(student),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoTab(Student student) {
    final avg = student.latestAverage;
    final String aiAdvice;
    final Color aiColor;
    if (student.statut == StudentStatus.suspendu) {
      aiAdvice =
          'Risque élevé : Dossier suspendu. Planifier un entretien pédagogique de réintégration.';
      aiColor = AppTheme.statusError;
    } else if (avg != null && avg < 10.5) {
      aiAdvice =
          'Risque modéré : Moyenne récente fragile (${avg.toStringAsFixed(2)}/20). Tutorat conseillé.';
      aiColor = AppTheme.statusSuspended;
    } else {
      aiAdvice =
          'Trajectoire favorable (${avg != null ? "${avg.toStringAsFixed(2)}/20" : "Nouvelle inscription"}) : Forte probabilité de réussite.';
      aiColor = AppTheme.statusActive;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Carte Avancement, Moyenne, Classement, Résultat & Classification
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
                        Icon(Icons.trending_up_rounded,
                            size: 20, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        const Text(
                          'Avancement & Résultats',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryCyan.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Année ${student.currentYear} / ${student.programDurationYears}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.secondaryCyan,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: student.progressRatio,
                    minHeight: 8,
                    color: student.statut == StudentStatus.diplome
                        ? AppTheme.statusGraduated
                        : AppTheme.secondaryCyan,
                    backgroundColor: AppTheme.secondaryCyan.withOpacity(0.15),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Progression du cursus : ${(student.progressRatio * 100).round()}% • ${student.remainingYearsLabel}',
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const Divider(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: _metricTile(
                        'Moyenne',
                        student.latestAverage != null
                            ? '${student.latestAverage!.toStringAsFixed(2)}/20'
                            : '--',
                        AppTheme.statusActive,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricTile(
                        'Classement',
                        student.latestRank != null
                            ? '${student.latestRank}/${student.latestTotalStudents ?? "?"}'
                            : '--',
                        const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _metricTile(
                        'Classification',
                        student.latestClassification,
                        AppTheme.accentIndigo,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricTile(
                        'Résultat annuel',
                        student.latestAnnualResult.label,
                        student.latestAnnualResult == AnnualResult.admis
                            ? AppTheme.statusActive
                            : (student.latestAnnualResult ==
                                    AnnualResult.redoublant
                                ? AppTheme.statusError
                                : AppTheme.statusSuspended),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _metricTile(
                        'Moyenne globale parcours',
                        student.cumulativeAverage != null
                            ? '${student.cumulativeAverage!.toStringAsFixed(2)}/20'
                            : '--',
                        AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metricTile(
                        'Relevés validés',
                        '${student.completedYearsCount} / ${student.programDurationYears} ans',
                        student.hasCompleteTranscriptsForGraduation
                            ? AppTheme.statusGraduated
                            : AppTheme.secondaryCyan,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  student.hasCompleteTranscriptsForGraduation
                      ? 'Tous les relevés, moyennes et statistiques du parcours sont validés (Diplômé).'
                      : 'Condition Diplômé : tous les relevés (notes + moyenne + classement) des ${student.programDurationYears} années doivent être validés.',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Analyse IA rapide
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: aiColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.auto_awesome, color: aiColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Diagnostic IA UniManager',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: aiColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        aiAdvice,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        _buildSectionCard(
          title: 'Affectation & Parcours',
          icon: Icons.school_outlined,
          children: [
            _buildDetailRow('Type d\'étudiant', student.studentType.label,
                isBold: true),
            _buildDetailRow('Filière', student.filiere, isBold: true),
            _buildDetailRow('Niveau', student.niveau),
            _buildDetailRow('Année du parcours',
                'Année ${student.currentYear} / ${student.programDurationYears}'),
            _buildDetailRow('Classe / Groupe', student.classe, highlight: true),
            _buildDetailRow('Statut', student.statut.label),
            if (student.statut == StudentStatus.suspendu &&
                student.suspensionReason != null &&
                student.suspensionReason!.isNotEmpty)
              _buildDetailRow(
                  'Cause de suspension', student.suspensionReason!,
                  isBold: true),
            if (student.matriculeHistory.isNotEmpty)
              _buildDetailRow('Ancien(s) matricule(s)',
                  student.matriculeHistory.join(', ')),
          ],
        ),
        const SizedBox(height: 16),

        _buildSectionCard(
          title: 'Coordonnées & Contact',
          icon: Icons.contact_mail_outlined,
          children: [
            _buildDetailRow('Email institutionnel', student.email),
            _buildDetailRow('Téléphone mobile', student.telephone),
            _buildDetailRow('Adresse de résidence', student.adresse),
          ],
        ),
        const SizedBox(height: 16),

        _buildSectionCard(
          title: 'État Civil & Identifiant Technique',
          icon: Icons.person_outline,
          children: [
            _buildDetailRow('ID Technique (intermodules)', student.id),
            _buildDetailRow('Nom', student.nom),
            _buildDetailRow('Prénom', student.prenom),
            _buildDetailRow(
                'Genre', student.genre == 'M' ? 'Masculin' : 'Féminin'),
            _buildDetailRow(
              'Date de naissance',
              '${student.dateNaissance.day.toString().padLeft(2, '0')}/${student.dateNaissance.month.toString().padLeft(2, '0')}/${student.dateNaissance.year}',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHistoryTab(Student student) {
    final Widget content = student.historique.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history_edu, size: 56, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                const Text(
                  'Aucun relevé annuel publié',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tant que le résultat n\'est pas publié, le statut reste "En cours".',
                  style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
            itemCount: student.historique.length,
            itemBuilder: (context, index) {
              final item = student.historique[index];
              final isPassed = item.annualResult == AnnualResult.admis;
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  tilePadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryCyan.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.academicYear,
                          style: const TextStyle(
                            color: AppTheme.secondaryCyan,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          if (item.rank != null)
                            Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Rang ${item.rank}/${item.totalStudents ?? "?"}',
                                style: const TextStyle(
                                  color: Color(0xFFB45309),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: (isPassed
                                      ? AppTheme.statusActive
                                      : AppTheme.statusError)
                                  .withOpacity(0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${item.average.toStringAsFixed(2)}/20',
                              style: TextStyle(
                                color: isPassed
                                    ? AppTheme.statusActive
                                    : AppTheme.statusError,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.level} - ${item.className}',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mention : ${item.mention} • ${item.decision}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  children: item.grades.isEmpty
                      ? [
                          const Text(
                            'Détail des matières disponible après publication Module 4.',
                            style: TextStyle(
                                fontSize: 12, color: Color(0xFF94A3B8)),
                          )
                        ]
                      : [
                          const Divider(),
                          ...item.grades.map(
                            (g) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${g.subjectCode} - ${g.subjectName} (coef ${g.coefficient})',
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                  Text(
                                    '${g.grade.toStringAsFixed(2)} / 20',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                      color: g.grade >= 10
                                          ? AppTheme.statusActive
                                          : AppTheme.statusError,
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
          );

    return Stack(
      children: [
        content,
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'fab_history',
            backgroundColor: AppTheme.primaryBlue,
            icon: const Icon(Icons.calculate_outlined, color: Colors.white),
            label: const Text(
              'Valider résultat annuel',
              style: TextStyle(color: Colors.white),
            ),
            onPressed: () => _showSimulateResultDialog(student),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsTab(Student student) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.upload_file),
              label: const Text('Téléverser un document universitaire'),
              onPressed: () => _showUploadDocumentDialog(student),
            ),
          ),
        ),
        Expanded(
          child: student.documents.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open_outlined,
                          size: 56, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      const Text(
                        'Aucun document administratif',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Utilisez le bouton ci-dessus pour téléverser une pièce (PDF, Image).',
                        style:
                            TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: student.documents.length,
                  itemBuilder: (context, index) {
                    final doc = student.documents[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.picture_as_pdf,
                              color: Colors.red, size: 24),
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
                            const SizedBox(height: 2),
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
                            doc.isVerified
                                ? const Tooltip(
                                    message: 'Document vérifié et validé',
                                    child: Icon(Icons.verified,
                                        color: Colors.teal, size: 20),
                                  )
                                : const Tooltip(
                                    message: 'En cours de validation',
                                    child: Icon(Icons.pending,
                                        color: Colors.amber, size: 20),
                                  ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red, size: 20),
                              tooltip: 'Supprimer le document',
                              onPressed: () =>
                                  _confirmDeleteDocument(student, doc),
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

  void _confirmDeleteDocument(Student student, StudentDocument doc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le document'),
        content: Text(
          'Voulez-vous supprimer définitivement "${doc.title}" (${doc.fileName}) ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.statusError),
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _repo.deleteDocument(student.id, doc.id);
                nav.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Document supprimé avec succès'),
                  ),
                );
              } catch (e) {
                nav.pop();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceAll('Exception: ', '')),
                    backgroundColor: AppTheme.statusError,
                  ),
                );
              }
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadAvatar(Student student) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    if (file.bytes == null) return;

    await _repo.uploadAvatar(student.id, file.bytes!, file.name);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo de profil téléversée avec succès'),
          backgroundColor: AppTheme.statusActive,
        ),
      );
    }
  }

  void _showUploadDocumentDialog(Student student) {
    final titleController = TextEditingController();
    String category = 'Identité';
    Uint8List? pickedBytes;
    String? pickedFileName;
    bool isUploading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Téléverser un document'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Titre du document *',
                  hintText: 'Ex: Attestation de scolarité',
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: [
                  'Identité',
                  'Baccalauréat',
                  'Attestation',
                  'Médical',
                  'Administratif',
                  'Autre'
                ]
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => category = val);
                },
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(
                  pickedFileName ?? 'Choisir un fichier (PDF, Image...)',
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: () async {
                  final res = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'doc', 'docx'],
                    withData: true,
                  );
                  if (res != null && res.files.isNotEmpty) {
                    final f = res.files.first;
                    if (f.bytes != null) {
                      setDialogState(() {
                        pickedBytes = f.bytes;
                        pickedFileName = f.name;
                        if (titleController.text.trim().isEmpty) {
                          titleController.text = f.name.split('.').first;
                        }
                      });
                    }
                  }
                },
              ),
              if (pickedBytes != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Fichier prêt : ${(pickedBytes!.length / 1024).toStringAsFixed(1)} Ko',
                    style: const TextStyle(
                        fontSize: 11.5, color: AppTheme.statusActive),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isUploading ? null : () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: isUploading
                  ? null
                  : () async {
                      if (titleController.text.trim().isEmpty ||
                          pickedBytes == null ||
                          pickedFileName == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Veuillez saisir un titre et sélectionner un fichier.')),
                        );
                        return;
                      }
                      setDialogState(() => isUploading = true);
                      final nav = Navigator.of(ctx);
                      final messenger = ScaffoldMessenger.of(context);
                      await _repo.uploadDocument(
                        student.id,
                        title: titleController.text.trim(),
                        category: category,
                        bytes: pickedBytes!,
                        fileName: pickedFileName!,
                      );
                      nav.pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Document téléversé avec succès'),
                          backgroundColor: AppTheme.statusActive,
                        ),
                      );
                    },
              child: isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Téléverser'),
            ),
          ],
        ),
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
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _metricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value,
      {bool isBold = false, bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                    isBold || highlight ? FontWeight.bold : FontWeight.w500,
                color: highlight ? AppTheme.secondaryCyan : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
