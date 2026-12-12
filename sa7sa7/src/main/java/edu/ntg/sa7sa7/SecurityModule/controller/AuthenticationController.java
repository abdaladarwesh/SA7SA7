package edu.ntg.sa7sa7.SecurityModule.controller;

import edu.ntg.sa7sa7.SecurityModule.config.CachingConfig;
import edu.ntg.sa7sa7.SecurityModule.dto.request.LoginEmailAndPasswordRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.request.LoginOTPRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.request.SignUpRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.request.ValidateOTPRequest;
import edu.ntg.sa7sa7.SecurityModule.dto.response.AuthenticationResponse;
import edu.ntg.sa7sa7.SecurityModule.dto.response.OTPResponse;
import edu.ntg.sa7sa7.SecurityModule.dto.response.ResponseDto;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TokenResponse;
import edu.ntg.sa7sa7.SecurityModule.service.AuthenticationService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.jspecify.annotations.NonNull;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseCookie;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.CookieValue;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@Slf4j
@RestController
@RequiredArgsConstructor
@RequestMapping("/api/v1/auth")
public class AuthenticationController {

    private final AuthenticationService authenticationService;

    @Value("${jwt.cookie.secure:false}")
    private boolean secureCookie;

    @PostMapping("/signup")
    public ResponseEntity<@NonNull ResponseDto<AuthenticationResponse>> signUp(
            @RequestBody @Valid SignUpRequest request
    ) {
        TokenResponse tokenResponse = authenticationService.signUp(
                request.getEmail(),
                request.getPassword(),
                request.getName()
        );

        return buildAuthResponseEntity(
                tokenResponse,
                "User Authenticated Successfully"
        );
    }

    @PostMapping("/login")
    public ResponseEntity<@NonNull ResponseDto<AuthenticationResponse>> login(
            @RequestBody @Valid LoginEmailAndPasswordRequest request
    ) {
        TokenResponse tokens = authenticationService.login(request.getEmail(), request.getPassword());

        return buildAuthResponseEntity(
                tokens,
                "User logged in successfully"
        );
    }

    @PostMapping("/otp/login")
    public ResponseEntity<@NonNull ResponseDto<OTPResponse>> loginWithOTP(
            @RequestBody @Valid LoginOTPRequest request
    ) {
        String otp = authenticationService.generateOTP(request.getEmail());

        log.debug("Generated OTP for user {}: {}", request.getEmail(), otp);

        return ResponseEntity.ok(
                ResponseDto.<OTPResponse>builder()
                        .message("OTP is sent")
                        .status(HttpStatus.OK.value())
                        .data(
                                OTPResponse.builder()
                                        .message("OTP is sent")
                                        .expires(System.currentTimeMillis() + CachingConfig.OTP_TTL.toMillis())
                                        .build()
                        )
                        .build()
        );
    }

    @PostMapping("/otp/validate")
    public ResponseEntity<@NonNull ResponseDto<AuthenticationResponse>> validateOTP(
            @RequestBody @Valid ValidateOTPRequest request
    ) {
        TokenResponse tokenResponse = authenticationService.loginWithOTP(request.getEmail(), request.getOtp());

        return buildAuthResponseEntity(
                tokenResponse,
                "User logged in successfully"
        );
    }

    @PostMapping("/refresh")
    public ResponseEntity<@NonNull ResponseDto<AuthenticationResponse>> refreshToken(
            @CookieValue(value = "refresh_token") String refreshToken
    ) {
        TokenResponse tokens = authenticationService.refreshToken(refreshToken);

        return buildAuthResponseEntity(
                tokens,
                "Token Refreshed Successfully"
        );
    }

    private ResponseEntity<@NonNull ResponseDto<AuthenticationResponse>> buildAuthResponseEntity(
            TokenResponse tokens,
            String message
    ) {
        ResponseCookie refreshTokenCookie = buildRefreshTokenCookie(tokens.getRefreshToken());

        return ResponseEntity.ok()
                .header(HttpHeaders.SET_COOKIE, refreshTokenCookie.toString())
                .body(
                        ResponseDto.<AuthenticationResponse>builder()
                                .status(HttpStatus.OK.value())
                                .message(message)
                                .data(
                                        AuthenticationResponse.builder()
                                                .accessToken(tokens.getAccessToken())
                                                .build()
                                )
                                .build()
                );
    }

    private ResponseCookie buildRefreshTokenCookie(String refreshToken) {
        return ResponseCookie.from("refresh_token", refreshToken)
                .path("/api/v1/auth")
                .httpOnly(true)
                .secure(secureCookie)
                .maxAge(CachingConfig.REFRESH_TOKEN_TTL)
                .sameSite("Strict")
                .build();
    }
}
