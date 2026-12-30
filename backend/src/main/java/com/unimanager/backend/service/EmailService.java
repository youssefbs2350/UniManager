package com.unimanager.backend.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

@Service
public class EmailService {

    private static final Logger log = LoggerFactory.getLogger(EmailService.class);

    private final JavaMailSender mailSender;
    private final String mailUsername;
    private final String mailPassword;

    public EmailService(
            JavaMailSender mailSender,
            @Value("${spring.mail.username:}") String mailUsername,
            @Value("${spring.mail.password:}") String mailPassword
    ) {
        this.mailSender = mailSender;
        this.mailUsername = mailUsername;
        this.mailPassword = mailPassword;
    }

    public boolean isSmtpConfigured() {
        return mailUsername != null && !mailUsername.isBlank()
                && mailPassword != null && !mailPassword.isBlank();
    }

    public void sendVerificationCode(String toEmail, String fullName, String code) {
        String subject = "UniManager - Code de vérification de votre email";
        String body = "Bonjour " + fullName + ",\n\n"
                + "Votre code de vérification UniManager est : " + code + "\n"
                + "Ce code est valable pendant 15 minutes.\n\n"
                + "Si vous n'êtes pas à l'origine de cette demande, ignorez cet email.\n"
                + "— L'équipe UniManager";
        sendEmail(toEmail, subject, body, code);
    }

    public void sendPasswordResetCode(String toEmail, String fullName, String code) {
        String subject = "UniManager - Réinitialisation de votre mot de passe";
        String body = "Bonjour " + fullName + ",\n\n"
                + "Vous avez demandé la réinitialisation de votre mot de passe.\n"
                + "Votre code de sécurité à 6 chiffres est : " + code + "\n"
                + "Ce code expire dans 15 minutes.\n\n"
                + "— L'équipe UniManager";
        sendEmail(toEmail, subject, body, code);
    }

    private void sendEmail(String toEmail, String subject, String body, String code) {
        if (!isSmtpConfigured()) {
            log.info("[UniManager Mail - Mode Démo] Destinataire={} | Sujet={} | Code={}",
                    toEmail, subject, code);
            return;
        }

        try {
            SimpleMailMessage message = new SimpleMailMessage();
            message.setFrom(mailUsername);
            message.setTo(toEmail);
            message.setSubject(subject);
            message.setText(body);
            mailSender.send(message);
            log.info("[UniManager Mail] Email envoyé avec succès à {}", toEmail);
        } catch (Exception e) {
            log.warn("[UniManager Mail] Échec d'envoi SMTP vers {} ({}). Code disponible en mode démo : {}",
                    toEmail, e.getMessage(), code);
        }
    }
}
