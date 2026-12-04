package com.pedropacheco.nutrition.backend.userAuth.controller;

import com.pedropacheco.nutrition.backend.userAuth.dto.*;
import com.pedropacheco.nutrition.backend.userAuth.service.AuthSessionService;
import com.pedropacheco.nutrition.backend.userAuth.service.UserAuthService;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class UserAuthController {
    private final UserAuthService authService;
    private final AuthSessionService sessions;
    private final UserAuthMapper mapper;

    public UserAuthController(UserAuthService authService, UserAuthMapper mapper, AuthSessionService sessions) {
        this.authService = authService;
        this.mapper = mapper;
        this.sessions = sessions;
    }

    @PostMapping("/register")
    public ResponseEntity<Void> registerUser(@RequestBody RegisterRequestDTO request) {
        authService.registerUser(request.getEmail(), request.getPassword(), request.getUserId());
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    @PostMapping("/login")
    public ResponseEntity<LoginResponseDTO> login(@RequestBody LoginRequestDTO request) {
        var credentials = sessions.login(request.getIdentifier(), request.getPassword());
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(mapper.toDTO(credentials));
    }

    @PostMapping("/refresh")
    public ResponseEntity<LoginResponseDTO> refresh(@RequestBody RefreshRequestDTO request) {
        return ResponseEntity.ok().cacheControl(CacheControl.noStore())
                .body(mapper.toDTO(sessions.refresh(request.refreshToken())));
    }

    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@RequestBody LogoutRequestDTO request) {
        sessions.logout(request.refreshToken());
        return ResponseEntity.noContent().build();
    }
}
