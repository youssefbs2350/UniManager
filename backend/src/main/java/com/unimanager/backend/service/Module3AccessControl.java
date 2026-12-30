package com.unimanager.backend.service;

import com.unimanager.backend.config.ForbiddenActionException;
import com.unimanager.backend.model.UserRole;
import org.springframework.stereotype.Component;

@Component
public class Module3AccessControl {

    public UserRole resolveRole(String roleHeader) {
        return UserRole.fromHeader(roleHeader);
    }

    public void requireAdmin(String roleHeader, String actionLabel) {
        UserRole role = resolveRole(roleHeader);
        if (role != UserRole.ADMINISTRATEUR) {
            throw new ForbiddenActionException(
                    "Accès refusé (" + role.name() + ") : seul l'Administrateur peut " + actionLabel + "."
            );
        }
    }

    public void requireScheduleManager(String roleHeader, String actionLabel) {
        UserRole role = resolveRole(roleHeader);
        if (role != UserRole.ADMINISTRATEUR && role != UserRole.RESPONSABLE_PEDAGOGIQUE) {
            throw new ForbiddenActionException(
                    "Accès refusé (" + role.name() + ") : action réservée à l'Administrateur ou au Responsable pédagogique (" + actionLabel + ")."
            );
        }
    }

    public void requireNotStudent(String roleHeader, String resourceLabel) {
        UserRole role = resolveRole(roleHeader);
        if (role == UserRole.ETUDIANT) {
            throw new ForbiddenActionException(
                    "Accès refusé (ETUDIANT) : consultation non autorisée pour " + resourceLabel + "."
            );
        }
    }
}
