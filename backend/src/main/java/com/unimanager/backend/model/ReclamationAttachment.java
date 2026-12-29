package com.unimanager.backend.model;

public class ReclamationAttachment {
    private String fileId;
    private String fileName;

    public ReclamationAttachment() {}

    public ReclamationAttachment(String fileId, String fileName) {
        this.fileId = fileId;
        this.fileName = fileName;
    }

    public String getFileId() { return fileId; }
    public void setFileId(String fileId) { this.fileId = fileId; }
    public String getFileName() { return fileName; }
    public void setFileName(String fileName) { this.fileName = fileName; }
}
