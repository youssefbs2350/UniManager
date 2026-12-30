// ignore_for_file: constant_identifier_names

enum ReclamationCategory { NOTES, ABSENCES, EMPLOI_DU_TEMPS, ADMINISTRATIF, AUTRE }

enum ReclamationPriority { BASSE, NORMALE, HAUTE, URGENTE }

enum ReclamationStatus { EN_ATTENTE, EN_COURS, RESOLUE, REJETEE }

class ReclamationAttachmentModel {
  final String fileId;
  final String fileName;

  const ReclamationAttachmentModel({required this.fileId, required this.fileName});

  factory ReclamationAttachmentModel.fromJson(Map<String, dynamic> json) =>
      ReclamationAttachmentModel(
        fileId: json['fileId']?.toString() ?? '',
        fileName: json['fileName']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {'fileId': fileId, 'fileName': fileName};
}

class ReclamationModel {
  final String id;
  final String reference;
  final String objet;
  final ReclamationCategory category;
  final String description;
  final ReclamationAttachmentModel? attachment;
  final String requesterId;
  final String requesterName;
  final String? classe;
  final String? matiereNom;
  final String? noteId;
  final String? noteSummary;
  final String? sessionId;
  final String? sessionSummary;
  final String? assignedResponsibleId;
  final String? assignedResponsibleName;
  final ReclamationPriority priority;
  final ReclamationStatus status;
  final DateTime dateCreation;
  final DateTime? dateCloture;
  final String? justification;

  const ReclamationModel({
    required this.id,
    required this.reference,
    required this.objet,
    required this.category,
    required this.description,
    this.attachment,
    required this.requesterId,
    required this.requesterName,
    this.classe,
    this.matiereNom,
    this.noteId,
    this.noteSummary,
    this.sessionId,
    this.sessionSummary,
    this.assignedResponsibleId,
    this.assignedResponsibleName,
    required this.priority,
    required this.status,
    required this.dateCreation,
    this.dateCloture,
    this.justification,
  });

  factory ReclamationModel.fromJson(Map<String, dynamic> json) {
    ReclamationCategory parseCategory(String? value) => ReclamationCategory.values
        .firstWhere((item) => item.name == value, orElse: () => ReclamationCategory.AUTRE);
    ReclamationPriority parsePriority(String? value) => ReclamationPriority.values
        .firstWhere((item) => item.name == value, orElse: () => ReclamationPriority.NORMALE);
    ReclamationStatus parseStatus(String? value) => ReclamationStatus.values
        .firstWhere((item) => item.name == value, orElse: () => ReclamationStatus.EN_ATTENTE);

    return ReclamationModel(
      id: json['id']?.toString() ?? '',
      reference: json['reference']?.toString() ?? '',
      objet: json['objet']?.toString() ?? '',
      category: parseCategory(json['category']?.toString()),
      description: json['description']?.toString() ?? '',
      attachment: json['attachment'] is Map
          ? ReclamationAttachmentModel.fromJson(Map<String, dynamic>.from(json['attachment']))
          : null,
      requesterId: json['requesterId']?.toString() ?? '',
      requesterName: json['requesterName']?.toString() ?? '',
      classe: json['classe']?.toString(),
      matiereNom: json['matiereNom']?.toString(),
      noteId: json['noteId']?.toString(),
      noteSummary: json['noteSummary']?.toString(),
      sessionId: json['sessionId']?.toString(),
      sessionSummary: json['sessionSummary']?.toString(),
      assignedResponsibleId: json['assignedResponsibleId']?.toString(),
      assignedResponsibleName: json['assignedResponsibleName']?.toString(),
      priority: parsePriority(json['priority']?.toString()),
      status: parseStatus(json['status']?.toString()),
      dateCreation: DateTime.tryParse(json['dateCreation']?.toString() ?? '') ?? DateTime.now(),
      dateCloture: DateTime.tryParse(json['dateCloture']?.toString() ?? ''),
      justification: json['justification']?.toString(),
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'objet': objet,
        'category': category.name,
        'description': description,
        'attachment': attachment?.toJson(),
        'priority': priority.name,
        'requesterName': requesterName,
        if (classe != null) 'classe': classe,
        if (matiereNom != null) 'matiereNom': matiereNom,
        if (noteId != null) 'noteId': noteId,
        if (noteSummary != null) 'noteSummary': noteSummary,
        if (sessionId != null) 'sessionId': sessionId,
        if (sessionSummary != null) 'sessionSummary': sessionSummary,
      };
}

class ReclamationResponseModel {
  final String id;
  final String reclamationId;
  final String authorId;
  final String authorName;
  final String message;
  final bool additionalInfoRequest;
  final DateTime dateCreation;

  const ReclamationResponseModel({
    required this.id,
    required this.reclamationId,
    required this.authorId,
    required this.authorName,
    required this.message,
    required this.additionalInfoRequest,
    required this.dateCreation,
  });

  factory ReclamationResponseModel.fromJson(Map<String, dynamic> json) =>
      ReclamationResponseModel(
        id: json['id']?.toString() ?? '',
        reclamationId: json['reclamationId']?.toString() ?? '',
        authorId: json['authorId']?.toString() ?? '',
        authorName: json['authorName']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        additionalInfoRequest: json['additionalInfoRequest'] == true,
        dateCreation: DateTime.tryParse(json['dateCreation']?.toString() ?? '') ?? DateTime.now(),
      );
}

class ReclamationHistoryModel {
  final String id;
  final String action;
  final String details;
  final String actorName;
  final DateTime dateAction;

  const ReclamationHistoryModel({
    required this.id,
    required this.action,
    required this.details,
    required this.actorName,
    required this.dateAction,
  });

  factory ReclamationHistoryModel.fromJson(Map<String, dynamic> json) =>
      ReclamationHistoryModel(
        id: json['id']?.toString() ?? '',
        action: json['action']?.toString() ?? '',
        details: json['details']?.toString() ?? '',
        actorName: json['actorName']?.toString() ?? '',
        dateAction: DateTime.tryParse(json['dateAction']?.toString() ?? '') ?? DateTime.now(),
      );
}

class ReclamationNotificationModel {
  final String id;
  final String reclamationId;
  final String title;
  final String message;
  final bool read;
  final DateTime dateCreation;

  const ReclamationNotificationModel({
    required this.id,
    required this.reclamationId,
    required this.title,
    required this.message,
    required this.read,
    required this.dateCreation,
  });

  factory ReclamationNotificationModel.fromJson(Map<String, dynamic> json) =>
      ReclamationNotificationModel(
        id: json['id']?.toString() ?? '',
        reclamationId: json['reclamationId']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        read: json['read'] == true,
        dateCreation: DateTime.tryParse(json['dateCreation']?.toString() ?? '') ?? DateTime.now(),
      );
}
