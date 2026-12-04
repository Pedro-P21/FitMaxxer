package com.pedropacheco.nutrition.backend.userAuth.dto;

public record RefreshRequestDTO(String refreshToken) {
    @Override public String toString() { return "RefreshRequestDTO[redacted]"; }
}
