import 'package:flutter/foundation.dart';
import '../models/student_model.dart';
import 'api_config.dart';
import 'auth_repository.dart';
import 'student_api_service.dart';

class StudentRepository extends ChangeNotifier {
  static final StudentRepository _instance = StudentRepository._internal();
  factory StudentRepository() => _instance;

  final StudentApiService _api = StudentApiService();

  StudentRepository._internal() {
    _initSeedData();
    if (ApiConfig.isOnline) {
      syncWithBackend();
    }
  }

  Future<void> syncWithBackend({bool includeArchived = false}) async {
    try {
      final remoteStudents = await _api.fetchStudents(includeArchived: includeArchived);
      _students.clear();
      _students.addAll(remoteStudents);
      notifyListeners();
    } catch (e) {
      debugPrint('Mode hors-ligne / Erreur Spring Boot : $e');
    }
  }

  final List<Student> _students = [];

  List<Student> get students => List.unmodifiable(_students);
  List<Student> get activeDirectoryStudents =>
      _students.where((s) => !s.isArchived).toList();

  // Statistiques en direct (hors archivés)
  int get totalCount => activeDirectoryStudents.length;
  int get inProgressCount =>
      activeDirectoryStudents.where((s) => s.statut == StudentStatus.en_cours).length;
  int get suspendedCount =>
      activeDirectoryStudents.where((s) => s.statut == StudentStatus.suspendu).length;
  int get graduatedCount =>
      activeDirectoryStudents.where((s) => s.statut == StudentStatus.diplome).length;
  int get alternantCount =>
      activeDirectoryStudents.where((s) => s.studentType == StudentType.alternant).length;

  List<String> get availableFilieres {
    final set = <String>{
      'Génie Logiciel',
      'Intelligence Artificielle & Data',
      'Systèmes & Réseaux Informatiques',
      'Cybersécurité',
      'Management des SI',
    };
    for (final f in AuthRepository().filieres) {
      if (f.nom.trim().isNotEmpty) {
        set.add(f.nom.trim());
      }
    }
    return set.toList();
  }

  List<String> get availableNiveaux => [
        'Licence 1 (L1)',
        'Licence 2 (L2)',
        'Licence 3 (L3)',
        'Mastère 1 (M1)',
        'Mastère 2 (M2)',
        'Cycle Ingénieur 1 (ING1)',
        'Cycle Ingénieur 2 (ING2)',
        'Cycle Ingénieur 3 (ING3)',
      ];

  bool isAlternanceAllowedForNiveau(String niveau) {
    return !niveau.toLowerCase().contains('licence');
  }

  int getDurationForNiveau(String niveau) {
    if (niveau.contains('Mastère') || niveau.contains('Master')) {
      return 2;
    }
    return 3; // Licence (3 ans) ou Cycle Ingénieur (3 ans)
  }

  List<String> getClassesForFiliere(String filiere) {
    switch (filiere) {
      case 'Génie Logiciel':
        return ['L3-GL-A', 'L3-GL-B', 'M1-GL', 'M2-GL', 'ING2-GL'];
      case 'Intelligence Artificielle & Data':
        return ['L3-IA-A', 'M1-DS', 'M2-IA', 'ING3-IA'];
      case 'Systèmes & Réseaux Informatiques':
        return ['L2-SRI', 'L3-SRI-A', 'M1-SRI', 'ING2-SRI'];
      case 'Cybersécurité':
        return ['M1-CYBER', 'M2-CYBER', 'ING3-CYBER'];
      case 'Management des SI':
        return ['L3-MSI', 'M1-MSI', 'M2-MSI'];
      default:
        return ['L1-COMMUN', 'L2-INFO'];
    }
  }

  // --- Règles de gestion & Validations ---

  bool isMatriculeUnique(String matricule, {String? excludeStudentId}) {
    final clean = matricule.trim().toUpperCase();
    return !_students.any(
        (s) => s.id != excludeStudentId && s.matricule.toUpperCase() == clean);
  }

  bool isEmailAvailable(String email,
      {String? excludeStudentId, StudentStatus status = StudentStatus.en_cours}) {
    if (status == StudentStatus.suspendu) return true;
    final clean = email.trim().toLowerCase();
    return !_students.any((s) =>
        s.id != excludeStudentId &&
        s.statut != StudentStatus.suspendu &&
        s.email.toLowerCase() == clean);
  }

  String resolveFiliereCode(String filiere) {
    final lower = filiere.toLowerCase();
    if (lower.contains('génie logiciel') || lower.contains('genie logiciel')) {
      return 'GL';
    }
    if (lower.contains('intelligence artificielle') || lower.contains('data')) {
      return 'IAD';
    }
    if (lower.contains('systèmes') ||
        lower.contains('réseaux') ||
        lower.contains('reseaux')) {
      return 'SRI';
    }
    if (lower.contains('cybersécurité') || lower.contains('cybersecurite')) {
      return 'CYBER';
    }
    if (lower.contains('management')) {
      return 'MSI';
    }
    final cleaned =
        filiere.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    return cleaned.length >= 3 ? cleaned.substring(0, 3) : cleaned;
  }

  /// Génère un matricule structuré PARCOURS_SPÉCIALITÉ_GENRE_ID
  /// Exemples : ALT_GL_F_0001, INIT_IAD_M_0002
  String generateNextMatricule(
      StudentType type, String filiere, String genre) {
    final parcoursCode = type == StudentType.alternant ? 'ALT' : 'INIT';
    final specCode = resolveFiliereCode(filiere);
    final genreCode = genre.trim().toUpperCase() == 'F' ? 'F' : 'M';
    int seq = _students.length + 1;
    String candidate;
    do {
      candidate =
          '${parcoursCode}_${specCode}_${genreCode}_${seq.toString().padLeft(4, '0')}';
      seq++;
    } while (!isMatriculeUnique(candidate));
    return candidate;
  }

  // --- CRUD Opérations ---

  Future<void> addStudent(Student student) async {
    if (student.statut == StudentStatus.diplome) {
      throw Exception(
          'Le statut "Diplômé" est calculé automatiquement et ne peut pas être saisi manuellement.');
    }

    final generatedMatricule = student.matricule.trim().isEmpty
        ? generateNextMatricule(
            student.studentType, student.filiere, student.genre)
        : student.matricule.trim().toUpperCase();

    if (!isMatriculeUnique(generatedMatricule)) {
      throw Exception('Le matricule $generatedMatricule est déjà attribué.');
    }
    if (!isEmailAvailable(student.email, status: student.statut)) {
      throw Exception(
          'L\'adresse email ${student.email} est déjà active sur un autre compte.');
    }
    if (student.classe.trim().isEmpty) {
      throw Exception('Un étudiant doit obligatoirement être rattaché à une classe.');
    }
    if (student.studentType == StudentType.alternant &&
        !isAlternanceAllowedForNiveau(student.niveau)) {
      throw Exception(
          'L\'alternance n\'est pas disponible en Licence (uniquement en Mastère ou Cycle Ingénieur).');
    }
    if (student.statut == StudentStatus.suspendu &&
        (student.suspensionReason == null ||
            student.suspensionReason!.trim().isEmpty)) {
      throw Exception(
          'La cause de suspension est obligatoire pour un étudiant suspendu.');
    }
    if (student.statut == StudentStatus.suspendu &&
        (student.suspensionReason == null ||
            student.suspensionReason!.trim().isEmpty)) {
      throw Exception(
          'La cause de suspension est obligatoire pour un étudiant suspendu.');
    }

    var created = student.copyWith(matricule: generatedMatricule);
    if (ApiConfig.isOnline) {
      try {
        created = await _api.createStudent(created);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Création locale (API indisponible) : $e');
      }
    }

    _students.insert(0, created);
    notifyListeners();
  }

  Future<void> updateStudent(Student student) async {
    final index = _students.indexWhere((s) => s.id == student.id);
    if (index == -1) throw Exception('Étudiant introuvable.');

    final existing = _students[index];
    if (student.statut == StudentStatus.diplome &&
        existing.statut != StudentStatus.diplome) {
      throw Exception(
          'Le statut "Diplômé" est calculé automatiquement à partir des résultats annuels.');
    }
    if (!isEmailAvailable(student.email,
        excludeStudentId: student.id, status: student.statut)) {
      throw Exception('Cette adresse email est déjà utilisée par un compte actif.');
    }
    if (student.studentType == StudentType.alternant &&
        !isAlternanceAllowedForNiveau(student.niveau)) {
      throw Exception(
          'L\'alternance n\'est pas disponible en Licence (uniquement en Mastère ou Cycle Ingénieur).');
    }
    if (student.statut == StudentStatus.suspendu &&
        (student.suspensionReason == null ||
            student.suspensionReason!.trim().isEmpty)) {
      throw Exception(
          'La cause de suspension est obligatoire pour un étudiant suspendu.');
    }
    if (student.statut == StudentStatus.suspendu &&
        (student.suspensionReason == null ||
            student.suspensionReason!.trim().isEmpty)) {
      throw Exception(
          'La cause de suspension est obligatoire pour un étudiant suspendu.');
    }

    // Règle CDC : Si le type, la spécialité ou le genre change, un nouveau matricule est généré et l'ancien conservé
    var toSave = student;
    if (student.studentType != existing.studentType ||
        student.filiere != existing.filiere ||
        student.genre != existing.genre) {
      final history = List<String>.from(existing.matriculeHistory)
        ..add(existing.matricule);
      toSave = student.copyWith(
        matricule: generateNextMatricule(
            student.studentType, student.filiere, student.genre),
        matriculeHistory: history,
      );
    }

    if (ApiConfig.isOnline) {
      try {
        toSave = await _api.updateStudent(toSave);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Mise à jour locale (API indisponible) : $e');
      }
    }

    _students[index] = toSave;
    notifyListeners();
  }

  /// Seul "En cours" ou "Suspendu" peut être saisi manuellement.
  Future<void> updateStatus(String id, StudentStatus newStatus,
      {String? suspensionReason}) async {
    if (newStatus == StudentStatus.diplome) {
      throw Exception('Le statut "Diplômé" ne peut pas être saisi manuellement.');
    }
    if (newStatus == StudentStatus.suspendu &&
        (suspensionReason == null || suspensionReason.trim().isEmpty)) {
      throw Exception(
          'La cause de suspension est obligatoire pour suspendre un étudiant.');
    }

    final index = _students.indexWhere((s) => s.id == id);
    if (index == -1) return;

    final current = _students[index];
    if (newStatus == StudentStatus.en_cours) {
      if (!isEmailAvailable(current.email,
          excludeStudentId: current.id, status: newStatus)) {
        throw Exception(
            'Impossible de réactiver : email déjà lié à un autre compte actif.');
      }
    }

    Student updated = current.copyWith(
      statut: newStatus,
      suspensionReason:
          newStatus == StudentStatus.suspendu ? suspensionReason!.trim() : null,
    );
    if (newStatus == StudentStatus.en_cours) {
      updated = _recalculateAcademicProgression(updated);
    }

    if (ApiConfig.isOnline) {
      try {
        updated = await _api.updateStatus(id, newStatus,
            suspensionReason: suspensionReason);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Changement statut local (API indisponible) : $e');
      }
    }

    _students[index] = updated;
    notifyListeners();
  }

  /// Calcul automatique du statut et de l'année à partir du relevé annuel (Module 4)
  Future<void> applyAnnualResult(String id, AcademicYearRecord record) async {
    final index = _students.indexWhere((s) => s.id == id);
    if (index == -1) return;

    final current = _students[index];
    final history = List<AcademicYearRecord>.from(current.historique)
      ..removeWhere((r) => r.academicYear == record.academicYear)
      ..add(record)
      ..sort((a, b) => a.academicYear.compareTo(b.academicYear));

    var updated = _recalculateAcademicProgression(
        current.copyWith(historique: history));

    if (ApiConfig.isOnline) {
      try {
        updated = await _api.applyAnnualResult(id, record);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Calcul résultat local (API indisponible) : $e');
      }
    }

    _students[index] = updated;
    notifyListeners();
  }

  Student _recalculateAcademicProgression(Student student) {
    final bool isSuspended = student.statut == StudentStatus.suspendu;
    final int duration =
        student.programDurationYears > 0 ? student.programDurationYears : 1;

    int year = 1;
    bool allYearsCompleteAndPassed = true;

    for (int y = 1; y <= duration; y++) {
      final rec = student.historique.where((r) => r.yearNumber == y).firstOrNull;
      if (rec == null ||
          rec.annualResult != AnnualResult.admis ||
          rec.average < 10.0 ||
          rec.rank == null ||
          rec.totalStudents == null ||
          rec.grades.isEmpty) {
        allYearsCompleteAndPassed = false;
        year = y;
        break;
      }
      year = (y + 1) <= duration ? (y + 1) : duration;
    }

    final StudentStatus computedStatus = allYearsCompleteAndPassed
        ? StudentStatus.diplome
        : StudentStatus.en_cours;

    return student.copyWith(
      currentYear: allYearsCompleteAndPassed ? duration : year,
      statut: isSuspended ? StudentStatus.suspendu : computedStatus,
    );
  }

  Future<void> toggleArchive(String id, bool archived) async {
    final index = _students.indexWhere((s) => s.id == id);
    if (index == -1) return;

    var updated = _students[index].copyWith(isArchived: archived);
    if (ApiConfig.isOnline) {
      try {
        updated = await _api.toggleArchive(id, archived);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Archivage local (API indisponible) : $e');
      }
    }

    _students[index] = updated;
    notifyListeners();
  }

  Future<void> uploadAvatar(
      String studentId, Uint8List bytes, String fileName) async {
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index == -1) return;

    String? fileId;
    if (ApiConfig.isOnline) {
      try {
        final uploaded = await _api.uploadFileBytes(
          bytes: bytes,
          fileName: fileName,
          studentId: studentId,
          category: 'avatar',
        );
        fileId = uploaded['fileId'];
      } catch (e) {
        debugPrint('Upload photo local (API indisponible) : $e');
      }
    }

    var updated = _students[index].copyWith(
      avatarFileId: fileId,
      avatarBytes: bytes,
    );
    await updateStudent(updated);
  }

  Future<void> uploadDocument(
    String studentId, {
    required String title,
    required String category,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index == -1) return;

    String? fileId;
    if (ApiConfig.isOnline) {
      try {
        final uploaded = await _api.uploadFileBytes(
          bytes: bytes,
          fileName: fileName,
          studentId: studentId,
          category: category,
        );
        fileId = uploaded['fileId'];
      } catch (e) {
        debugPrint('Upload document local (API indisponible) : $e');
      }
    }

    final newDoc = StudentDocument(
      id: 'doc_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      category: category,
      fileName: fileName,
      fileId: fileId,
      uploadDate: DateTime.now(),
      isVerified: true,
    );

    if (ApiConfig.isOnline) {
      try {
        final remoteStudent = await _api.addDocument(studentId, newDoc);
        _students[index] = remoteStudent;
        notifyListeners();
        return;
      } catch (e) {
        debugPrint('Ajout document local (API indisponible) : $e');
      }
    }

    final updatedList = List<StudentDocument>.from(_students[index].documents)
      ..add(newDoc);
    _students[index] = _students[index].copyWith(documents: updatedList);
    notifyListeners();
  }

  Future<void> deleteDocument(String studentId, String docId) async {
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index == -1) return;

    if (ApiConfig.isOnline) {
      try {
        final remoteStudent = await _api.deleteDocument(studentId, docId);
        _students[index] = remoteStudent;
        notifyListeners();
        return;
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression document local (API indisponible) : $e');
      }
    }

    final updatedList = List<StudentDocument>.from(_students[index].documents)
      ..removeWhere((d) => d.id == docId);
    _students[index] = _students[index].copyWith(documents: updatedList);
    notifyListeners();
  }

  Future<void> deleteStudent(String id) async {
    if (ApiConfig.isOnline) {
      try {
        await _api.deleteStudent(id);
      } on ApiBusinessException {
        rethrow;
      } catch (e) {
        debugPrint('Suppression locale (API indisponible) : $e');
      }
    }

    _students.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  Student? getById(String id) {
    try {
      return _students.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  // --- Recherche & Filtres ---

  List<Student> filterStudents({
    String query = '',
    StudentStatus? statusFilter,
    StudentType? typeFilter,
    String? filiereFilter,
    bool showArchived = false,
    String sortBy = 'name_asc',
  }) {
    var result = _students.where((s) => s.isArchived == showArchived).toList();

    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((s) {
        return s.nom.toLowerCase().contains(q) ||
            s.prenom.toLowerCase().contains(q) ||
            s.matricule.toLowerCase().contains(q) ||
            s.email.toLowerCase().contains(q) ||
            s.classe.toLowerCase().contains(q);
      }).toList();
    }

    if (statusFilter != null) {
      result = result.where((s) => s.statut == statusFilter).toList();
    }

    if (typeFilter != null) {
      result = result.where((s) => s.studentType == typeFilter).toList();
    }

    if (filiereFilter != null &&
        filiereFilter.isNotEmpty &&
        filiereFilter != 'Toutes') {
      result = result.where((s) => s.filiere == filiereFilter).toList();
    }

    switch (sortBy) {
      case 'name_asc':
        result.sort((a, b) => a.nom.compareTo(b.nom));
        break;
      case 'name_desc':
        result.sort((a, b) => b.nom.compareTo(a.nom));
        break;
      case 'matricule':
        result.sort((a, b) => a.matricule.compareTo(b.matricule));
        break;
      case 'date':
        result.sort((a, b) => b.dateCreation.compareTo(a.dateCreation));
        break;
    }

    return result;
  }

  void _initSeedData() {
    _students.addAll([
      Student(
        id: 'std_01',
        studentType: StudentType.initial,
        matricule: 'INIT_GL_F_0001',
        nom: 'Benali',
        prenom: 'Yasmine',
        dateNaissance: DateTime(2003, 4, 15),
        email: 'yasmine.benali@unimanager.edu',
        telephone: '+212 6 12 34 56 78',
        filiere: 'Génie Logiciel',
        niveau: 'Licence 3 (L3)',
        classe: 'L3-GL-A',
        currentYear: 3,
        programDurationYears: 3,
        statut: StudentStatus.en_cours,
        genre: 'F',
        adresse: 'Résidence Universitaire Al-Amal, Bâtiment C',
        documents: [
          StudentDocument(
            id: 'doc_1',
            title: 'Carte Nationale d\'Identité (CNIE)',
            category: 'Identité',
            fileName: 'cnie_yasmine_benali.pdf',
            uploadDate: DateTime(2025, 9, 2),
            isVerified: true,
          ),
          StudentDocument(
            id: 'doc_2',
            title: 'Attestation du Baccalauréat Scientifique',
            category: 'Baccalauréat',
            fileName: 'bac_scientifique_2022.pdf',
            uploadDate: DateTime(2025, 9, 2),
            isVerified: true,
          ),
        ],
        historique: [
          AcademicYearRecord(
            academicYear: '2023-2024',
            yearNumber: 1,
            level: 'Licence 1',
            className: 'L1-INFO-C',
            average: 15.65,
            rank: 3,
            totalStudents: 42,
            annualResult: AnnualResult.admis,
            mention: 'Bien',
            decision: 'Admis en 2ème année',
            grades: [
              SubjectGrade(subjectCode: 'ALG101', subjectName: 'Algorithmique & C', coefficient: 3, grade: 16.5),
              SubjectGrade(subjectCode: 'WEB102', subjectName: 'Développement Web', coefficient: 2, grade: 15.0),
              SubjectGrade(subjectCode: 'MAT103', subjectName: 'Analyse & Algèbre', coefficient: 2, grade: 15.0),
            ],
          ),
          AcademicYearRecord(
            academicYear: '2024-2025',
            yearNumber: 2,
            level: 'Licence 2',
            className: 'L2-INFO-A',
            average: 16.20,
            rank: 1,
            totalStudents: 38,
            annualResult: AnnualResult.admis,
            mention: 'Très Bien',
            decision: 'Admis en 3ème année (Major)',
            grades: [
              SubjectGrade(subjectCode: 'POO201', subjectName: 'Java Orienté Objet', coefficient: 3, grade: 17.0),
              SubjectGrade(subjectCode: 'BDD202', subjectName: 'Bases de Données', coefficient: 3, grade: 16.0),
              SubjectGrade(subjectCode: 'RES203', subjectName: 'Réseaux TCP/IP', coefficient: 2, grade: 15.3),
            ],
          ),
        ],
      ),
      Student(
        id: 'std_02',
        studentType: StudentType.alternant,
        matricule: 'ALT_IAD_M_0002',
        nom: 'El Amrani',
        prenom: 'Karim',
        dateNaissance: DateTime(2002, 11, 20),
        email: 'karim.elamrani@unimanager.edu',
        telephone: '+212 6 98 76 54 32',
        filiere: 'Intelligence Artificielle & Data',
        niveau: 'Mastère 1 (M1)',
        classe: 'M1-DS',
        currentYear: 1,
        programDurationYears: 2,
        statut: StudentStatus.en_cours,
        genre: 'M',
        adresse: '12 Avenue des Nations Unies, Quartier Agdal',
        documents: [
          StudentDocument(
            id: 'doc_4',
            title: 'Licence Fondamentale en Informatique',
            category: 'Attestation',
            fileName: 'diplome_licence_info.pdf',
            uploadDate: DateTime(2025, 9, 10),
            isVerified: true,
          ),
        ],
        historique: [
          AcademicYearRecord(
            academicYear: '2024-2025',
            yearNumber: 3,
            level: 'Licence 3',
            className: 'L3-INFO-B',
            average: 14.90,
            rank: 4,
            totalStudents: 35,
            annualResult: AnnualResult.admis,
            mention: 'Bien',
            decision: 'Admis en Mastère',
            grades: [
              SubjectGrade(subjectCode: 'ML301', subjectName: 'Machine Learning', coefficient: 3, grade: 15.5),
              SubjectGrade(subjectCode: 'PYT302', subjectName: 'Python Data Science', coefficient: 3, grade: 14.3),
            ],
          ),
        ],
      ),
      Student(
        id: 'std_03',
        studentType: StudentType.initial,
        matricule: 'INIT_SRI_F_0003',
        nom: 'Tazi',
        prenom: 'Salma',
        dateNaissance: DateTime(2004, 2, 8),
        email: 'salma.tazi@unimanager.edu',
        telephone: '+212 6 55 44 33 22',
        filiere: 'Systèmes & Réseaux Informatiques',
        niveau: 'Licence 2 (L2)',
        classe: 'L2-SRI',
        currentYear: 2,
        programDurationYears: 3,
        statut: StudentStatus.en_cours,
        genre: 'F',
        adresse: '45 Rue Ibn Battouta',
        documents: [
          StudentDocument(
            id: 'doc_6',
            title: 'Carte d\'Identité Nationale',
            category: 'Identité',
            fileName: 'cnie_salma.pdf',
            uploadDate: DateTime(2025, 9, 15),
            isVerified: true,
          ),
        ],
        historique: [
          AcademicYearRecord(
            academicYear: '2024-2025',
            yearNumber: 1,
            level: 'Licence 1',
            className: 'L1-INFO-A',
            average: 13.50,
            rank: 8,
            totalStudents: 40,
            annualResult: AnnualResult.admis,
            mention: 'Assez Bien',
            decision: 'Admis en 2ème année',
            grades: [
              SubjectGrade(subjectCode: 'SYS101', subjectName: 'Systèmes Linux', coefficient: 3, grade: 14.0),
              SubjectGrade(subjectCode: 'MAT102', subjectName: 'Mathématiques', coefficient: 2, grade: 12.75),
            ],
          ),
        ],
      ),
      Student(
        id: 'std_04',
        studentType: StudentType.alternant,
        matricule: 'ALT_CYBER_M_0004',
        nom: 'Mansouri',
        prenom: 'Omar',
        dateNaissance: DateTime(2001, 7, 30),
        email: 'omar.mansouri@unimanager.edu',
        telephone: '+212 6 22 11 00 99',
        filiere: 'Cybersécurité',
        niveau: 'Mastère 2 (M2)',
        classe: 'M2-CYBER',
        currentYear: 2,
        programDurationYears: 2,
        statut: StudentStatus.diplome,
        genre: 'M',
        adresse: '88 Boulevard Hassan II',
        documents: [
          StudentDocument(
            id: 'doc_7',
            title: 'Attestation de Réussite Finale',
            category: 'Attestation',
            fileName: 'attestation_reussite_m2.pdf',
            uploadDate: DateTime(2025, 7, 10),
            isVerified: true,
          ),
        ],
        historique: [
          AcademicYearRecord(
            academicYear: '2023-2024',
            yearNumber: 1,
            level: 'Mastère 1',
            className: 'M1-CYBER',
            average: 16.40,
            rank: 2,
            totalStudents: 28,
            annualResult: AnnualResult.admis,
            mention: 'Très Bien',
            decision: 'Admis en M2',
            grades: [
              SubjectGrade(subjectCode: 'NET401', subjectName: 'Sécurité Réseaux', coefficient: 3, grade: 16.8),
              SubjectGrade(subjectCode: 'SYS402', subjectName: 'Systèmes & Kernel', coefficient: 3, grade: 16.0),
            ],
          ),
          AcademicYearRecord(
            academicYear: '2024-2025',
            yearNumber: 2,
            level: 'Mastère 2',
            className: 'M2-CYBER',
            average: 17.10,
            rank: 1,
            totalStudents: 26,
            annualResult: AnnualResult.admis,
            mention: 'Très Bien',
            decision: 'Diplômé - Major de promotion',
            grades: [
              SubjectGrade(subjectCode: 'SEC501', subjectName: 'Pentesting & Audit', coefficient: 4, grade: 17.5),
              SubjectGrade(subjectCode: 'CRY502', subjectName: 'Cryptographie Avancée', coefficient: 3, grade: 16.6),
            ],
          ),
        ],
      ),
      Student(
        id: 'std_05',
        studentType: StudentType.initial,
        matricule: 'INIT_GL_M_0005',
        nom: 'Chraibi',
        prenom: 'Mehdi',
        dateNaissance: DateTime(2003, 10, 12),
        email: 'mehdi.chraibi@unimanager.edu',
        telephone: '+212 6 77 88 99 00',
        filiere: 'Génie Logiciel',
        niveau: 'Licence 2 (L2)',
        classe: 'L2-GL-B',
        currentYear: 2,
        programDurationYears: 3,
        statut: StudentStatus.suspendu,
        suspensionReason: 'Congé médical temporaire et redoublement L2',
        genre: 'M',
        adresse: 'Résidence Universitaire Al-Amal, Bâtiment B',
        documents: [
          StudentDocument(
            id: 'doc_8',
            title: 'Demande de Suspension Académique Temporaire',
            category: 'Administratif',
            fileName: 'demande_suspension_medicale.pdf',
            uploadDate: DateTime(2025, 10, 5),
            isVerified: true,
          ),
        ],
        historique: [
          AcademicYearRecord(
            academicYear: '2023-2024',
            yearNumber: 1,
            level: 'Licence 1',
            className: 'L1-INFO-B',
            average: 11.20,
            rank: 24,
            totalStudents: 40,
            annualResult: AnnualResult.admis,
            mention: 'Passable',
            decision: 'Admis en L2',
            grades: [
              SubjectGrade(subjectCode: 'ALG101', subjectName: 'Algorithmique', coefficient: 3, grade: 11.5),
              SubjectGrade(subjectCode: 'MAT102', subjectName: 'Mathématiques', coefficient: 2, grade: 10.8),
            ],
          ),
          AcademicYearRecord(
            academicYear: '2024-2025',
            yearNumber: 2,
            level: 'Licence 2',
            className: 'L2-GL-B',
            average: 8.95,
            rank: 36,
            totalStudents: 38,
            annualResult: AnnualResult.redoublant,
            mention: 'Insuffisant',
            decision: 'Redoublant',
            grades: [
              SubjectGrade(subjectCode: 'POO201', subjectName: 'Java Orienté Objet', coefficient: 3, grade: 8.5),
              SubjectGrade(subjectCode: 'BDD202', subjectName: 'Bases de Données', coefficient: 3, grade: 9.4),
            ],
          ),
        ],
      ),
      Student(
        id: 'std_06',
        studentType: StudentType.alternant,
        matricule: 'ALT_MSI_F_0006',
        nom: 'Berrada',
        prenom: 'Amina',
        dateNaissance: DateTime(2003, 5, 25),
        email: 'amina.berrada@unimanager.edu',
        telephone: '+212 6 43 21 87 65',
        filiere: 'Management des SI',
        niveau: 'Mastère 1 (M1)',
        classe: 'M1-MSI',
        currentYear: 1,
        programDurationYears: 2,
        statut: StudentStatus.en_cours,
        genre: 'F',
        adresse: '33 Avenue Mohammed VI',
      ),
    ]);
  }
}
