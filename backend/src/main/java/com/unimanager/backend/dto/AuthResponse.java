package com.unimanager.backend.dto;

import com.unimanager.backend.model.User;

public class AuthResponse {
    private String token;
    private String refreshToken;
    private String tokenType = "Bearer";
    private long expiresIn;
    private User user;
    private boolean requiresVerification;
    private boolean requiresTwoFactor;
    private boolean mustChangePassword;
    private String devVerificationCode;
    private String message;

    public AuthResponse() {}

    public AuthResponse(String token, long expiresIn, User user) {
        this.token = token;
        this.expiresIn = expiresIn;
        this.user = user;
        this.requiresVerification = false;
        this.requiresTwoFactor = false;
        this.mustChangePassword = user != null && user.isMustChangePassword();
    }

    public static AuthResponse withTokens(String token, String refreshToken, long expiresIn, User user) {
        AuthResponse res = new AuthResponse(token, expiresIn, user);
        res.setRefreshToken(refreshToken);
        return res;
    }

    public static AuthResponse pendingVerification(User user, String devCode, String message) {
        AuthResponse res = new AuthResponse();
        res.setUser(user);
        res.setRequiresVerification(true);
        res.setDevVerificationCode(devCode);
        res.setMessage(message);
        return res;
    }

    public static AuthResponse pendingTwoFactor(User user, String message) {
        AuthResponse res = new AuthResponse();
        res.setUser(user);
        res.setRequiresTwoFactor(true);
        res.setMessage(message);
        return res;
    }

    public String getToken() { return token; }
    public void setToken(String token) { this.token = token; }

    public String getRefreshToken() { return refreshToken; }
    public void setRefreshToken(String refreshToken) { this.refreshToken = refreshToken; }

    public String getTokenType() { return tokenType; }
    public void setTokenType(String tokenType) { this.tokenType = tokenType; }

    public long getExpiresIn() { return expiresIn; }
    public void setExpiresIn(long expiresIn) { this.expiresIn = expiresIn; }

    public User getUser() { return user; }
    public void setUser(User user) { this.user = user; }

    public boolean isRequiresVerification() { return requiresVerification; }
    public void setRequiresVerification(boolean requiresVerification) { this.requiresVerification = requiresVerification; }

    public boolean isRequiresTwoFactor() { return requiresTwoFactor; }
    public void setRequiresTwoFactor(boolean requiresTwoFactor) { this.requiresTwoFactor = requiresTwoFactor; }

    public boolean isMustChangePassword() { return mustChangePassword; }
    public void setMustChangePassword(boolean mustChangePassword) { this.mustChangePassword = mustChangePassword; }

    public String getDevVerificationCode() { return devVerificationCode; }
    public void setDevVerificationCode(String devVerificationCode) { this.devVerificationCode = devVerificationCode; }

    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }
}
