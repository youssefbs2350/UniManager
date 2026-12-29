package com.unimanager.backend.dto;

import com.unimanager.backend.model.ReclamationAttachment;
import jakarta.validation.constraints.NotBlank;

public record ReponseRequest(
        @NotBlank(message = "Le message est obligatoire") String message,
        boolean additionalInfoRequest,
        ReclamationAttachment attachment
) {}
