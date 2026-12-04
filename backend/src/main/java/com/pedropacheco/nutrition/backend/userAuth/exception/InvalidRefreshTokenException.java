package com.pedropacheco.nutrition.backend.userAuth.exception;

import org.springframework.security.authentication.BadCredentialsException;

public class InvalidRefreshTokenException extends BadCredentialsException {
    public InvalidRefreshTokenException() { super("Invalid or expired refresh credentials. Please log in again."); }
}
