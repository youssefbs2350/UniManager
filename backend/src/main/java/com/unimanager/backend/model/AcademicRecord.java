package com.unimanager.backend.model;

import java.util.ArrayList;
import java.util.List;

public class AcademicRecord {
    private String academicYear;
    private int yearNumber;
    private String level;
    private String className;
    private double average;
    private Integer rank;
    private Integer totalStudents;
    private AnnualResult annualResult = AnnualResult.admis;
    private String mention;
    private String decision;
    private List<SubjectGrade> grades = new ArrayList<>();

    public AcademicRecord() {}

    public AcademicRecord(
            String academicYear,
            int yearNumber,
            String level,
            String className,
            double average,
            Integer rank,
            Integer totalStudents,
            AnnualResult annualResult,
            String mention,
            String decision,
            List<SubjectGrade> grades) {
        this.academicYear = academicYear;
        this.yearNumber = yearNumber;
        this.level = level;
        this.className = className;
        this.average = average;
        this.rank = rank;
        this.totalStudents = totalStudents;
        this.annualResult = annualResult != null ? annualResult : AnnualResult.en_attente;
        this.mention = mention;
        this.decision = decision;
        this.grades = grades != null ? grades : new ArrayList<>();
    }

    public String getAcademicYear() { return academicYear; }
    public void setAcademicYear(String academicYear) { this.academicYear = academicYear; }

    public int getYearNumber() { return yearNumber; }
    public void setYearNumber(int yearNumber) { this.yearNumber = yearNumber; }

    public String getLevel() { return level; }
    public void setLevel(String level) { this.level = level; }

    public String getClassName() { return className; }
    public void setClassName(String className) { this.className = className; }

    public double getAverage() { return average; }
    public void setAverage(double average) { this.average = average; }

    public Integer getRank() { return rank; }
    public void setRank(Integer rank) { this.rank = rank; }

    public Integer getTotalStudents() { return totalStudents; }
    public void setTotalStudents(Integer totalStudents) { this.totalStudents = totalStudents; }

    public AnnualResult getAnnualResult() { return annualResult; }
    public void setAnnualResult(AnnualResult annualResult) { this.annualResult = annualResult; }

    public String getMention() { return mention; }
    public void setMention(String mention) { this.mention = mention; }

    public String getDecision() { return decision; }
    public void setDecision(String decision) { this.decision = decision; }

    public List<SubjectGrade> getGrades() { return grades; }
    public void setGrades(List<SubjectGrade> grades) { this.grades = grades != null ? grades : new ArrayList<>(); }
}
