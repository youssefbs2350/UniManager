package com.unimanager.backend.service;

import com.unimanager.backend.config.ForbiddenActionException;
import com.unimanager.backend.model.UserRole;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class Module3AccessControlTest {

    private final Module3AccessControl accessControl = new Module3AccessControl();

    @Test
    void shouldResolveRolesFromHeaders() {
        assertEquals(UserRole.ADMINISTRATEUR, accessControl.resolveRole(null));
        assertEquals(UserRole.ADMINISTRATEUR, accessControl.resolveRole("Administrateur"));
        assertEquals(UserRole.RESPONSABLE_PEDAGOGIQUE, accessControl.resolveRole("Responsable pédagogique"));
        assertEquals(UserRole.ENSEIGNANT, accessControl.resolveRole("Enseignant"));
        assertEquals(UserRole.ETUDIANT, accessControl.resolveRole("Étudiant"));
    }

    @Test
    void shouldEnforceAdminOnlyForSubjectsAndRoomsManagement() {
        assertDoesNotThrow(() -> accessControl.requireAdmin("ADMINISTRATEUR", "créer une salle"));
        assertThrows(ForbiddenActionException.class,
                () -> accessControl.requireAdmin("RESPONSABLE_PEDAGOGIQUE", "créer une salle"));
        assertThrows(ForbiddenActionException.class,
                () -> accessControl.requireAdmin("ENSEIGNANT", "créer une matière"));
        assertThrows(ForbiddenActionException.class,
                () -> accessControl.requireAdmin("ETUDIANT", "supprimer une matière"));
    }

    @Test
    void shouldAllowAdminAndResponsableToManageScheduleButDenyTeacherAndStudent() {
        assertDoesNotThrow(() -> accessControl.requireScheduleManager("ADMINISTRATEUR", "planifier"));
        assertDoesNotThrow(() -> accessControl.requireScheduleManager("RESPONSABLE_PEDAGOGIQUE", "planifier"));
        assertThrows(ForbiddenActionException.class,
                () -> accessControl.requireScheduleManager("ENSEIGNANT", "planifier"));
        assertThrows(ForbiddenActionException.class,
                () -> accessControl.requireScheduleManager("ETUDIANT", "planifier"));
    }

    @Test
    void shouldDenyStudentFromRoomsAndSubjectsEndpoints() {
        assertDoesNotThrow(() -> accessControl.requireNotStudent("ENSEIGNANT", "les salles"));
        assertThrows(ForbiddenActionException.class,
                () -> accessControl.requireNotStudent("ETUDIANT", "les salles"));
    }
}
