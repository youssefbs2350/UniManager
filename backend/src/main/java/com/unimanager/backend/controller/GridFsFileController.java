package com.unimanager.backend.controller;

import com.mongodb.BasicDBObject;
import com.mongodb.DBObject;
import com.mongodb.client.gridfs.model.GridFSFile;
import org.bson.types.ObjectId;
import org.springframework.core.io.InputStreamResource;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.data.mongodb.gridfs.GridFsOperations;
import org.springframework.data.mongodb.gridfs.GridFsTemplate;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.Map;

@RestController
@RequestMapping("/api/files")
@CrossOrigin(origins = "*")
public class GridFsFileController {

    private final GridFsTemplate gridFsTemplate;
    private final GridFsOperations gridFsOperations;

    public GridFsFileController(GridFsTemplate gridFsTemplate, GridFsOperations gridFsOperations) {
        this.gridFsTemplate = gridFsTemplate;
        this.gridFsOperations = gridFsOperations;
    }

    @PostMapping("/upload")
    public ResponseEntity<Map<String, String>> uploadFile(
            @RequestParam("file") MultipartFile file,
            @RequestParam(value = "studentId", required = false) String studentId,
            @RequestParam(value = "category", defaultValue = "document") String category
    ) throws IOException {
        DBObject metadata = new BasicDBObject();
        metadata.put("studentId", studentId);
        metadata.put("category", category);
        metadata.put("contentType", file.getContentType());

        ObjectId fileId = gridFsTemplate.store(
                file.getInputStream(),
                file.getOriginalFilename(),
                file.getContentType(),
                metadata
        );

        return ResponseEntity.ok(Map.of(
                "fileId", fileId.toHexString(),
                "fileName", file.getOriginalFilename() != null ? file.getOriginalFilename() : "fichier"
        ));
    }

    @GetMapping("/{id}")
    public ResponseEntity<InputStreamResource> downloadFile(@PathVariable String id) throws IOException {
        GridFSFile gridFSFile = gridFsTemplate.findOne(new Query(Criteria.where("_id").is(id)));
        if (gridFSFile == null) {
            return ResponseEntity.notFound().build();
        }

        var resource = gridFsOperations.getResource(gridFSFile);
        String contentType = gridFSFile.getMetadata() != null && gridFSFile.getMetadata().get("_contentType") != null
                ? gridFSFile.getMetadata().get("_contentType").toString()
                : MediaType.APPLICATION_OCTET_STREAM_VALUE;

        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(contentType))
                .header(HttpHeaders.CONTENT_DISPOSITION, "inline; filename=\"" + gridFSFile.getFilename() + "\"")
                .body(new InputStreamResource(resource.getInputStream()));
    }
}
