package com.unimanager.backend.model;

public class SubjectGrade {
    private String subjectCode;
    private String subjectName;
    private double coefficient;
    private double grade;

    public SubjectGrade() {}

    public SubjectGrade(String subjectCode, String subjectName, double coefficient, double grade) {
        this.subjectCode = subjectCode;
        this.subjectName = subjectName;
        this.coefficient = coefficient;
        this.grade = grade;
    }

    public String getSubjectCode() { return subjectCode; }
    public void setSubjectCode(String subjectCode) { this.subjectCode = subjectCode; }

    public String getSubjectName() { return subjectName; }
    public void setSubjectName(String subjectName) { this.subjectName = subjectName; }

    public double getCoefficient() { return coefficient; }
    public void setCoefficient(double coefficient) { this.coefficient = coefficient; }

    public double getGrade() { return grade; }
    public void setGrade(double grade) { this.grade = grade; }
}
