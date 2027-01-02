package com.unimanager.backend.service;

import com.unimanager.backend.dto.ActionRequest;
import com.unimanager.backend.dto.ReclamationCreateRequest;
import com.unimanager.backend.dto.ReponseRequest;
import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.mongodb.core.MongoTemplate;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.time.Duration;
import java.time.Instant;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class ReclamationService {
    private final ReclamationMongoRepository reclamationRepository;
    private final ReponseReclamationMongoRepository reponseRepository;
    private final HistoriqueReclamationMongoRepository historiqueRepository;
    private final NotificationReclamationMongoRepository notificationRepository;
    private final MongoTemplate mongoTemplate;
    private final StudentMongoRepository studentRepository;
    private final NoteMongoRepository noteRepository;
    private final ScheduleSessionMongoRepository sessionRepository;
    private final CourseMongoRepository courseRepository;

    public ReclamationService(
            ReclamationMongoRepository reclamationRepository,
            ReponseReclamationMongoRepository reponseRepository,
            HistoriqueReclamationMongoRepository historiqueRepository,
            NotificationReclamationMongoRepository notificationRepository,
            MongoTemplate mongoTemplate) {
        this(reclamationRepository, reponseRepository, historiqueRepository, notificationRepository, mongoTemplate,
                null, null, null, null);
    }

    @Autowired
    public ReclamationService(
            ReclamationMongoRepository reclamationRepository,
            ReponseReclamationMongoRepository reponseRepository,
            HistoriqueReclamationMongoRepository historiqueRepository,
            NotificationReclamationMongoRepository notificationRepository,
            MongoTemplate mongoTemplate,
            StudentMongoRepository studentRepository,
            NoteMongoRepository noteRepository,
            ScheduleSessionMongoRepository sessionRepository,
            CourseMongoRepository courseRepository) {
        this.reclamationRepository = reclamationRepository;
        this.reponseRepository = reponseRepository;
        this.historiqueRepository = historiqueRepository;
        this.notificationRepository = notificationRepository;
        this.mongoTemplate = mongoTemplate;
        this.studentRepository = studentRepository;
        this.noteRepository = noteRepository;
        this.sessionRepository = sessionRepository;
        this.courseRepository = courseRepository;
    }

    public boolean isStaff(String role) {
        if (role == null) return false;
        String normalized = role.trim().toUpperCase();
        return normalized.equals("ADMINISTRATEUR")
                || normalized.equals("ADMIN")
                || normalized.equals("RESPONSABLE_PEDAGOGIQUE")
                || normalized.equals("SCOLARITE")
                || normalized.equals("ENSEIGNANT")
                || normalized.equals("RESPONSABLE_RECLAMATIONS")
                || normalized.equals("STAFF");
    }

    private boolean isTeacherRole(String role) {
        return role != null && role.trim().equalsIgnoreCase("ENSEIGNANT");
    }

    private void requireIdentity(String userId) {
        if (userId == null || userId.isBlank()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Identité requise (X-User-Id)");
        }
    }

    private Reclamation getAccessible(String id, String userId, String role) {
        requireIdentity(userId);
        Reclamation reclamation = reclamationRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Réclamation introuvable"));
        if (!isStaff(role) && !userId.equals(reclamation.getRequesterId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès réservé au demandeur ou au personnel autorisé");
        }
        return reclamation;
    }

    public Reclamation create(ReclamationCreateRequest request, String userId, String role, String requesterName) {
        requireIdentity(userId);
        if (isTeacherRole(role) && (request.category() == ReclamationCategory.NOTES
                || request.category() == ReclamationCategory.ABSENCES)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                    "Un enseignant ne peut pas créer une réclamation étudiante (notes/absences) ; il peut uniquement soumettre une demande administrative, d'emploi du temps ou autre.");
        }
        Reclamation reclamation = new Reclamation();
        reclamation.setReference(generateReference());
        reclamation.setObjet(request.objet().trim());
        reclamation.setCategory(request.category());
        reclamation.setDescription(request.description().trim());
        reclamation.setAttachment(request.attachment());
        reclamation.setRequesterId(userId);
        reclamation.setRequesterName(request.requesterName() != null && !request.requesterName().isBlank()
                ? request.requesterName().trim() : requesterName);
        validateAndBindStudentContext(reclamation, request, userId, role);
        reclamation.setPriority(request.priority() != null ? request.priority() : ReclamationPriority.NORMALE);
        reclamation.setStatus(ReclamationStatus.EN_ATTENTE);
        Reclamation saved = reclamationRepository.save(reclamation);
        addHistory(saved, "CREATION", "Réclamation créée", userId, requesterName);
        return saved;
    }

    private void validateAndBindStudentContext(Reclamation reclamation, ReclamationCreateRequest request, String userId, String role) {
        String classe = request.classe();
        String matiereNom = request.matiereNom();
        String noteId = request.noteId();
        String noteSummary = request.noteSummary();
        String sessionId = request.sessionId();
        String sessionSummary = request.sessionSummary();

        Student student = (studentRepository != null && userId != null && !userId.isBlank())
                ? studentRepository.findById(userId).orElse(null)
                : null;
        if (student != null && (classe == null || classe.isBlank())) {
            classe = student.getClasse();
        }

        if (!isStaff(role) && student != null) {
            if (noteId != null && !noteId.isBlank() && noteRepository != null) {
                NoteRecord note = noteRepository.findById(noteId)
                        .orElseThrow(() -> new IllegalArgumentException("Note introuvable : " + noteId));
                if (!student.getId().equals(note.getStudentId())) {
                    throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                            "Vous ne pouvez réclamer que sur vos propres notes.");
                }
                if (matiereNom == null || matiereNom.isBlank()) matiereNom = note.getMatiereNom();
                if (noteSummary == null || noteSummary.isBlank()) {
                    noteSummary = note.getMatiereNom() + " (" + note.getType() + " : " + note.getValeur() + "/20)";
                }
            }

            if (sessionId != null && !sessionId.isBlank() && sessionRepository != null) {
                ScheduleSession session = sessionRepository.findById(sessionId)
                        .orElseThrow(() -> new IllegalArgumentException("Séance introuvable : " + sessionId));
                if (student.getClasse() != null && !student.getClasse().equalsIgnoreCase(session.getClasse())) {
                    throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                            "Cette séance n'appartient pas à votre classe (" + student.getClasse() + ").");
                }
                if (matiereNom == null || matiereNom.isBlank()) matiereNom = session.getMatiereLibelle();
                if (sessionSummary == null || sessionSummary.isBlank()) {
                    sessionSummary = session.getMatiereLibelle() + " • " + session.getDate() + " " + session.getHeureDebut() + "-" + session.getHeureFin();
                }
            }

            if (matiereNom != null && !matiereNom.isBlank()
                    && (request.category() == ReclamationCategory.NOTES
                    || request.category() == ReclamationCategory.ABSENCES
                    || request.category() == ReclamationCategory.EMPLOI_DU_TEMPS)) {
                String targetSubject = matiereNom.trim();
                boolean allowedInNotes = noteRepository != null && noteRepository.findByStudentId(student.getId())
                        .stream().anyMatch(n -> n.getMatiereNom() != null && n.getMatiereNom().equalsIgnoreCase(targetSubject));
                boolean allowedInSchedule = sessionRepository != null && sessionRepository.findAll()
                        .stream().anyMatch(s -> student.getClasse() != null
                                && student.getClasse().equalsIgnoreCase(s.getClasse())
                                && s.getMatiereLibelle() != null
                                && s.getMatiereLibelle().equalsIgnoreCase(targetSubject));
                boolean allowedInCourses = courseRepository != null && courseRepository.findAll()
                        .stream().anyMatch(c -> !c.isArchived()
                                && student.getClasse() != null
                                && student.getClasse().equalsIgnoreCase(c.getClasse())
                                && c.getMatiereLibelle() != null
                                && c.getMatiereLibelle().equalsIgnoreCase(targetSubject));
                if (!allowedInNotes && !allowedInSchedule && !allowedInCourses) {
                    throw new IllegalArgumentException(
                            "La matière '" + targetSubject + "' ne fait pas partie de votre classe (" + student.getClasse() + ") ni de votre emploi du temps.");
                }
            }
        }

        reclamation.setClasse(classe);
        reclamation.setMatiereNom(matiereNom);
        reclamation.setNoteId(noteId);
        reclamation.setNoteSummary(noteSummary);
        reclamation.setSessionId(sessionId);
        reclamation.setSessionSummary(sessionSummary);
    }

    private String generateReference() {
        String reference;
        do {
            reference = "REC-" + java.time.Year.now().getValue() + "-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();
        } while (reclamationRepository.existsByReferenceIgnoreCase(reference));
        return reference;
    }

    public List<Reclamation> search(String userId, String role, String query, ReclamationStatus status,
                                    ReclamationCategory category, ReclamationPriority priority,
                                    Instant from, Instant to) {
        requireIdentity(userId);
        List<Criteria> criteria = new ArrayList<>();
        if (!isStaff(role)) {
            criteria.add(Criteria.where("requesterId").is(userId));
        }
        if (status != null) criteria.add(Criteria.where("status").is(status));
        if (category != null) criteria.add(Criteria.where("category").is(category));
        if (priority != null) criteria.add(Criteria.where("priority").is(priority));
        if (from != null || to != null) {
            Criteria date = Criteria.where("dateCreation");
            if (from != null) date.gte(from);
            if (to != null) date.lte(to);
            criteria.add(date);
        }
        if (query != null && !query.isBlank()) {
            String escaped = java.util.regex.Pattern.quote(query.trim());
            criteria.add(new Criteria().orOperator(
                    Criteria.where("reference").regex(escaped, "i"),
                    Criteria.where("objet").regex(escaped, "i"),
                    Criteria.where("description").regex(escaped, "i")
            ));
        }

        Query mongoQuery = criteria.isEmpty() ? new Query() : new Query(new Criteria().andOperator(criteria.toArray(new Criteria[0])));
        mongoQuery.with(org.springframework.data.domain.Sort.by(org.springframework.data.domain.Sort.Direction.DESC, "dateDerniereActivite"));
        return mongoTemplate.find(mongoQuery, Reclamation.class);
    }

    public Reclamation get(String id, String userId, String role) {
        return getAccessible(id, userId, role);
    }

    public Reclamation update(String id, ReclamationCreateRequest request, String userId, String role, String actorName) {
        Reclamation reclamation = getAccessible(id, userId, role);
        if (!userId.equals(reclamation.getRequesterId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Seul le demandeur peut modifier sa réclamation");
        }
        if (reclamation.getStatus() != ReclamationStatus.EN_ATTENTE) {
            throw new IllegalArgumentException("Une réclamation ne peut être modifiée que lorsqu'elle est en attente");
        }
        reclamation.setObjet(request.objet().trim());
        reclamation.setCategory(request.category());
        reclamation.setDescription(request.description().trim());
        if (request.attachment() != null) reclamation.setAttachment(request.attachment());
        reclamation.setDateModification(Instant.now());
        reclamation.setDateDerniereActivite(Instant.now());
        Reclamation saved = reclamationRepository.save(reclamation);
        addHistory(saved, "MODIFICATION", "Informations de la réclamation modifiées", userId, actorName);
        return saved;
    }

    public Reclamation cancel(String id, String justification, String userId, String role, String actorName) {
        Reclamation reclamation = getAccessible(id, userId, role);
        if (!userId.equals(reclamation.getRequesterId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Seul le demandeur peut annuler sa réclamation");
        }
        if (reclamation.getStatus() != ReclamationStatus.EN_ATTENTE) {
            throw new IllegalArgumentException("Une réclamation ne peut être annulée que lorsqu'elle est en attente");
        }
        reclamation.setStatus(ReclamationStatus.REJETEE);
        reclamation.setDateCloture(Instant.now());
        reclamation.setDateModification(Instant.now());
        reclamation.setDateDerniereActivite(Instant.now());
        reclamation.setJustification(justification == null || justification.isBlank()
                ? "Annulation demandée par le demandeur" : justification.trim());
        Reclamation saved = reclamationRepository.save(reclamation);
        addHistory(saved, "ANNULATION", saved.getJustification(), userId, actorName);
        notify(saved.getRequesterId(), saved, "Réclamation annulée", "Votre réclamation " + saved.getReference() + " a été annulée.");
        return saved;
    }

    public Reclamation assign(String id, ActionRequest request, String userId, String role, String actorName) {
        requireStaff(role);
        Reclamation reclamation = getAccessible(id, userId, role);
        if (request.responsibleId() == null || request.responsibleId().isBlank()) {
            throw new IllegalArgumentException("Le responsable est obligatoire");
        }
        reclamation.setAssignedResponsibleId(request.responsibleId().trim());
        reclamation.setAssignedResponsibleName(request.responsibleName());
        reclamation.setDateDerniereActivite(Instant.now());
        Reclamation saved = reclamationRepository.save(reclamation);
        addHistory(saved, "AFFECTATION", "Affectée à " + request.responsibleName(), userId, actorName);
        notify(request.responsibleId(), saved, "Réclamation assignée", "La réclamation " + saved.getReference() + " vous a été assignée.");
        return saved;
    }

    public Reclamation priority(String id, ActionRequest request, String userId, String role, String actorName) {
        requireStaff(role);
        Reclamation reclamation = getAccessible(id, userId, role);
        ReclamationPriority priority;
        try {
            priority = ReclamationPriority.valueOf(request.priority().trim().toUpperCase());
        } catch (Exception ex) {
            throw new IllegalArgumentException("Priorité invalide");
        }
        reclamation.setPriority(priority);
        reclamation.setDateDerniereActivite(Instant.now());
        Reclamation saved = reclamationRepository.save(reclamation);
        addHistory(saved, "PRIORITE", "Priorité changée en " + priority, userId, actorName);
        notify(saved.getRequesterId(), saved, "Priorité modifiée", "La priorité de " + saved.getReference() + " est maintenant " + priority + ".");
        return saved;
    }

    public Reclamation changeStatus(String id, ActionRequest request, String userId, String role, String actorName) {
        requireStaff(role);
        Reclamation reclamation = getAccessible(id, userId, role);
        ReclamationStatus next;
        try {
            next = ReclamationStatus.valueOf(request.status().trim().toUpperCase());
        } catch (Exception ex) {
            throw new IllegalArgumentException("Statut invalide");
        }
        validateTransition(reclamation.getStatus(), next, request.justification());
        reclamation.setStatus(next);
        reclamation.setDateDerniereActivite(Instant.now());
        if (next == ReclamationStatus.RESOLUE || next == ReclamationStatus.REJETEE) {
            reclamation.setDateCloture(Instant.now());
            reclamation.setJustification(request.justification().trim());
        } else {
            reclamation.setJustification(null);
        }
        Reclamation saved = reclamationRepository.save(reclamation);
        addHistory(saved, "CHANGEMENT_STATUT", "Statut : " + next + (request.justification() != null ? " - " + request.justification() : ""), userId, actorName);
        notify(saved.getRequesterId(), saved, "Statut modifié",
                next == ReclamationStatus.RESOLUE ? "Votre réclamation " + saved.getReference() + " est résolue."
                : next == ReclamationStatus.REJETEE ? "Votre réclamation " + saved.getReference() + " a été rejetée."
                : "Le traitement de " + saved.getReference() + " est en cours.");
        return saved;
    }

    private void validateTransition(ReclamationStatus current, ReclamationStatus next, String justification) {
        if (current == ReclamationStatus.RESOLUE || current == ReclamationStatus.REJETEE) {
            throw new IllegalArgumentException("Une réclamation clôturée ne peut plus changer de statut");
        }
        if (next == ReclamationStatus.RESOLUE || next == ReclamationStatus.REJETEE) {
            if (justification == null || justification.isBlank()) {
                throw new IllegalArgumentException("Une justification obligatoire est requise pour résoudre ou rejeter");
            }
        }
        boolean allowed = (current == ReclamationStatus.EN_ATTENTE && (next == ReclamationStatus.EN_COURS || next == ReclamationStatus.REJETEE))
                || (current == ReclamationStatus.EN_COURS && (next == ReclamationStatus.RESOLUE || next == ReclamationStatus.REJETEE));
        if (!allowed) throw new IllegalArgumentException("Transition de statut interdite : " + current + " -> " + next);
    }

    public ReponseReclamation respond(String id, ReponseRequest request, String userId, String role, String actorName) {
        requireStaff(role);
        Reclamation reclamation = getAccessible(id, userId, role);
        if (reclamation.getStatus() == ReclamationStatus.RESOLUE || reclamation.getStatus() == ReclamationStatus.REJETEE) {
            throw new IllegalArgumentException("Impossible de répondre à une réclamation clôturée");
        }
        ReponseReclamation response = new ReponseReclamation();
        response.setReclamationId(id);
        response.setAuthorId(userId);
        response.setAuthorName(actorName);
        response.setMessage(request.message().trim());
        response.setAdditionalInfoRequest(request.additionalInfoRequest());
        response.setAttachment(request.attachment());
        ReponseReclamation saved = reponseRepository.save(response);

        if (reclamation.getStatus() == ReclamationStatus.EN_ATTENTE) {
            reclamation.setStatus(ReclamationStatus.EN_COURS);
        }
        reclamation.setDateModification(Instant.now());
        reclamation.setDateDerniereActivite(Instant.now());
        reclamationRepository.save(reclamation);

        addHistory(reclamation, request.additionalInfoRequest() ? "DEMANDE_INFORMATION" : "REPONSE",
                request.additionalInfoRequest() ? "Informations supplémentaires demandées" : "Réponse ajoutée",
                userId, actorName);
        notify(reclamation.getRequesterId(), reclamation,
                request.additionalInfoRequest() ? "Informations supplémentaires demandées" : "Réponse reçue",
                request.additionalInfoRequest() ? "Des informations supplémentaires sont demandées pour " + reclamation.getReference() + "."
                        : "Une réponse a été ajoutée à " + reclamation.getReference() + ".");
        return saved;
    }

    public ReponseReclamation requestInformation(String id, ReponseRequest request, String userId, String role, String actorName) {
        ReponseRequest infoRequest = new ReponseRequest(request.message(), true, request.attachment());
        return respond(id, infoRequest, userId, role, actorName);
    }

    public List<ReponseReclamation> responses(String id, String userId, String role) {
        getAccessible(id, userId, role);
        return reponseRepository.findByReclamationIdOrderByDateCreationAsc(id);
    }

    public List<HistoriqueReclamation> history(String id, String userId, String role) {
        getAccessible(id, userId, role);
        return historiqueRepository.findByReclamationIdOrderByDateActionAsc(id);
    }

    public Map<String, Object> stats(String userId, String role) {
        requireIdentity(userId);
        if (!isStaff(role)) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Statistiques réservées au personnel autorisé");
        List<Reclamation> all = reclamationRepository.findAll();
        long total = all.size();
        long pending = all.stream().filter(r -> r.getStatus() == ReclamationStatus.EN_ATTENTE).count();
        long inProgress = all.stream().filter(r -> r.getStatus() == ReclamationStatus.EN_COURS).count();
        long resolved = all.stream().filter(r -> r.getStatus() == ReclamationStatus.RESOLUE).count();
        long rejected = all.stream().filter(r -> r.getStatus() == ReclamationStatus.REJETEE).count();

        Map<String, Long> categories = Arrays.stream(ReclamationCategory.values())
                .collect(Collectors.toMap(Enum::name, c -> all.stream().filter(r -> r.getCategory() == c).count()));
        Map<String, Long> priorities = Arrays.stream(ReclamationPriority.values())
                .collect(Collectors.toMap(Enum::name, p -> all.stream().filter(r -> r.getPriority() == p).count()));

        double averageHours = all.stream()
                .filter(r -> r.getDateCloture() != null)
                .mapToDouble(r -> Duration.between(r.getDateCreation(), r.getDateCloture()).toMinutes() / 60.0)
                .average().orElse(0.0);

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("total", total);
        result.put("pending", pending);
        result.put("inProgress", inProgress);
        result.put("resolved", resolved);
        result.put("rejected", rejected);
        result.put("categoryDistribution", categories);
        result.put("priorityDistribution", priorities);
        result.put("averageProcessingHours", Math.round(averageHours * 10.0) / 10.0);
        return result;
    }

    public List<NotificationReclamation> notifications(String userId) {
        requireIdentity(userId);
        return notificationRepository.findByRecipientIdOrderByDateCreationDesc(userId);
    }

    public NotificationReclamation readNotification(String id, String userId) {
        requireIdentity(userId);
        NotificationReclamation notification = notificationRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Notification introuvable"));
        if (!userId.equals(notification.getRecipientId())) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Accès interdit");
        notification.setRead(true);
        return notificationRepository.save(notification);
    }

    private void requireStaff(String role) {
        if (!isStaff(role)) throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Action réservée au personnel autorisé");
    }

    private void addHistory(Reclamation reclamation, String action, String details, String actorId, String actorName) {
        historiqueRepository.save(new HistoriqueReclamation(
                reclamation.getId(), action, details,
                actorId, actorName == null || actorName.isBlank() ? actorId : actorName));
    }

    private void notify(String recipientId, Reclamation reclamation, String title, String message) {
        if (recipientId == null || recipientId.isBlank()) return;
        NotificationReclamation notification = new NotificationReclamation();
        notification.setRecipientId(recipientId);
        notification.setReclamationId(reclamation.getId());
        notification.setTitle(title);
        notification.setMessage(message);
        notificationRepository.save(notification);
    }
}
