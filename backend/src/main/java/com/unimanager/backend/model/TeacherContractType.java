package com.unimanager.backend.model;

public enum TeacherContractType {
    permanent("PERM"),
    vacataire("VAC"),
    contractuel("CONT");

    private final String shortCode;

    TeacherContractType(String shortCode) {
        this.shortCode = shortCode;
    }

    public String getShortCode() {
        return shortCode;
    }
}
