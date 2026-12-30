package com.unimanager.backend.dto;

import com.unimanager.backend.model.ReclamationAttachment;
import com.unimanager.backend.model.ReclamationCategory;
import com.unimanager.backend.model.ReclamationPriority;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record ReclamationCreateRequest(
        @NotBlank(message = "L'objet est obligatoire") String objet,
        @NotNull(message = "La catégorie est obligatoire") ReclamationCategory category,
        @NotBlank(message = "La description est obligatoire") String description,
        ReclamationAttachment attachment,
        ReclamationPriority priority,
        String requesterName,
        String classe,
        String matiereNom,
        String noteId,
        String noteSummary,
        String sessionId,
        String sessionSummary
) {
    public ReclamationCreateRequest(
            String objet,
            ReclamationCategory category,
            String description,
            ReclamationAttachment attachment,
            ReclamationPriority priority,
            String requesterName
    ) {
        this(objet, category, description, attachment, priority, requesterName,
                null, null, null, null, null, null);
    }
}
