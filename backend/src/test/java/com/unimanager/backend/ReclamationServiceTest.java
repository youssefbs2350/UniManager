package com.unimanager.backend;

import com.unimanager.backend.dto.ReclamationCreateRequest;
import com.unimanager.backend.model.*;
import com.unimanager.backend.repository.*;
import com.unimanager.backend.service.ReclamationService;
import org.junit.jupiter.api.Test;
import org.springframework.data.mongodb.core.MongoTemplate;
import org.springframework.web.server.ResponseStatusException;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class ReclamationServiceTest {
    private ReclamationService service() {
        ReclamationMongoRepository reclamations = mock(ReclamationMongoRepository.class);
        when(reclamations.save(any(Reclamation.class))).thenAnswer(invocation -> invocation.getArgument(0));
        when(reclamations.existsByReferenceIgnoreCase(anyString())).thenReturn(false);
        return new ReclamationService(
                reclamations,
                mock(ReponseReclamationMongoRepository.class),
                mock(HistoriqueReclamationMongoRepository.class),
                mock(NotificationReclamationMongoRepository.class),
                mock(MongoTemplate.class));
    }

    @Test
    void createsComplaintForAuthenticatedRequester() {
        ReclamationService service = service();
        ReclamationCreateRequest request = new ReclamationCreateRequest(
                "Note incorrecte", ReclamationCategory.NOTES,
                "La note finale doit être vérifiée", null,
                ReclamationPriority.HAUTE, "Étudiant Test");

        Reclamation created = service.create(request, "student-1", "ETUDIANT", "Étudiant Test");

        assertNotNull(created.getReference());
        assertTrue(created.getReference().startsWith("REC-"));
        assertEquals("student-1", created.getRequesterId());
        assertEquals(ReclamationStatus.EN_ATTENTE, created.getStatus());
    }

    @Test
    void rejectsRequesterWithoutIdentity() {
        ReclamationService service = service();
        ReclamationCreateRequest request = new ReclamationCreateRequest(
                "Objet", ReclamationCategory.AUTRE, "Description", null,
                ReclamationPriority.NORMALE, null);

        assertThrows(ResponseStatusException.class,
                () -> service.create(request, "", "ETUDIANT", "Utilisateur"));
    }

    @Test
    void rejectsStaffActionForRequester() {
        ReclamationService service = service();
        var request = new com.unimanager.backend.dto.ActionRequest(
                null, null, "URGENTE", null, null, null);

        assertThrows(ResponseStatusException.class,
                () -> service.priority("missing-id", request, "student-1", "ETUDIANT", "Étudiant"));
    }
}
