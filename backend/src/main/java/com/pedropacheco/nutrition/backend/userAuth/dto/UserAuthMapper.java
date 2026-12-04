package com.pedropacheco.nutrition.backend.userAuth.dto;

import com.pedropacheco.nutrition.backend.userAuth.service.SessionCredentials;
import org.springframework.stereotype.Component;

@Component
public class UserAuthMapper {
    public LoginResponseDTO toDTO(SessionCredentials credentials) {
        return new LoginResponseDTO(credentials);
    }
}
