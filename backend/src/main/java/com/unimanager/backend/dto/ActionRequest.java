package com.unimanager.backend.dto;

public record ActionRequest(
        String responsibleId,
        String responsibleName,
        String priority,
        String status,
        String justification,
        String message
) {}
