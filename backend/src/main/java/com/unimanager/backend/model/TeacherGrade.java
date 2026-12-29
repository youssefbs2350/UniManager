package com.unimanager.backend.model;

public enum TeacherGrade {
    professeur(12.0),
    maitre_conferences(14.0),
    maitre_assistant(16.0),
    assistant(18.0),
    ingenieur_pedagogique(10.0);

    private final double defaultMaxWeeklyHours;

    TeacherGrade(double defaultMaxWeeklyHours) {
        this.defaultMaxWeeklyHours = defaultMaxWeeklyHours;
    }

    public double getDefaultMaxWeeklyHours() {
        return defaultMaxWeeklyHours;
    }
}
