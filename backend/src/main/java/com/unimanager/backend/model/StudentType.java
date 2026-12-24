package com.unimanager.backend.model;

public enum StudentType {
    alternant,
    initial;

    public String getMatriculePrefix() {
        return this == alternant ? "ALTERNANT" : "INITIAL";
    }
}
