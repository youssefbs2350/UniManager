package com.unimanager.backend.model;

public class TeacherCourseAssignment {
    private String id;
    private String subjectCode;
    private String subjectName;
    private CourseSessionType sessionType = CourseSessionType.cm;
    private String filiere;
    private String className;
    private String day;
    private String timeSlot;
    private String room;
    private double weeklyHours = 1.5;
    private String semester = "S1 2026-2027";

    public TeacherCourseAssignment() {}

    public TeacherCourseAssignment(
            String id,
            String subjectCode,
            String subjectName,
            CourseSessionType sessionType,
            String filiere,
            String className,
            String day,
            String timeSlot,
            String room,
            double weeklyHours,
            String semester
    ) {
        this.id = id;
        this.subjectCode = subjectCode;
        this.subjectName = subjectName;
        this.sessionType = sessionType != null ? sessionType : CourseSessionType.cm;
        this.filiere = filiere;
        this.className = className;
        this.day = day;
        this.timeSlot = timeSlot;
        this.room = room;
        this.weeklyHours = weeklyHours;
        this.semester = semester != null ? semester : "S1 2026-2027";
    }

    public String getSlotKey() {
        return day + "_" + timeSlot;
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getSubjectCode() { return subjectCode; }
    public void setSubjectCode(String subjectCode) { this.subjectCode = subjectCode; }

    public String getSubjectName() { return subjectName; }
    public void setSubjectName(String subjectName) { this.subjectName = subjectName; }

    public CourseSessionType getSessionType() { return sessionType; }
    public void setSessionType(CourseSessionType sessionType) {
        this.sessionType = sessionType != null ? sessionType : CourseSessionType.cm;
    }

    public String getFiliere() { return filiere; }
    public void setFiliere(String filiere) { this.filiere = filiere; }

    public String getClassName() { return className; }
    public void setClassName(String className) { this.className = className; }

    public String getDay() { return day; }
    public void setDay(String day) { this.day = day; }

    public String getTimeSlot() { return timeSlot; }
    public void setTimeSlot(String timeSlot) { this.timeSlot = timeSlot; }

    public String getRoom() { return room; }
    public void setRoom(String room) { this.room = room; }

    public double getWeeklyHours() { return weeklyHours; }
    public void setWeeklyHours(double weeklyHours) { this.weeklyHours = weeklyHours; }

    public String getSemester() { return semester; }
    public void setSemester(String semester) { this.semester = semester; }
}
