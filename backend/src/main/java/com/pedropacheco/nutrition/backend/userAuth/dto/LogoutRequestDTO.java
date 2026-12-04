package com.pedropacheco.nutrition.backend.userAuth.dto;

public record LogoutRequestDTO(String refreshToken) {
    @Override public String toString() { return "LogoutRequestDTO[redacted]"; }
}
