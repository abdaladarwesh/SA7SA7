package edu.ntg.sa7sa7.SecurityModule.service.impl;

import edu.ntg.sa7sa7.SecurityModule.config.CachingConfig;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TokenResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;
import edu.ntg.sa7sa7.SecurityModule.exception.BadOTPException;
import edu.ntg.sa7sa7.SecurityModule.exception.RefreshTokenInvalidException;
import edu.ntg.sa7sa7.SecurityModule.exception.TooManyRequestsException;
import edu.ntg.sa7sa7.SecurityModule.exception.UserAlreadyExistsException;
import edu.ntg.sa7sa7.SecurityModule.repository.UserRepository;
import edu.ntg.sa7sa7.SecurityModule.service.JwtService;
import edu.ntg.sa7sa7.SecurityModule.service.OtpStore;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.cache.Cache;
import org.springframework.cache.CacheManager;
import org.springframework.cache.concurrent.ConcurrentMapCache;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthenticationServiceImplTest {

    private static final String TEST_SECRET = "dGVzdC1zZWNyZXQta2V5LXRoYXQtaXMtYXQtbGVhc3QtMzItYnl0ZXMtbG9uZyE=";
    private static final String CACHE_NAME = "refresh_token";

    @Mock
    private UserRepository userRepository;
    @Mock
    private CacheManager cacheManager;
    @Mock
    private OtpStore otpStore;

    private JwtService jwtService;
    private PasswordEncoder passwordEncoder;
    private Cache refreshTokenCache;
    private AuthenticationServiceImpl authenticationService;

    @BeforeEach
    void setUp() {
        jwtService = new JwtServiceImpl(TEST_SECRET, "sa7sa7-test");
        passwordEncoder = PasswordEncoderFactories.createDelegatingPasswordEncoder();
        refreshTokenCache = new ConcurrentMapCache(CACHE_NAME);

        authenticationService = new AuthenticationServiceImpl(
                userRepository,
                jwtService,
                passwordEncoder,
                cacheManager,
                otpStore
        );
        ReflectionTestUtils.setField(authenticationService, "refreshTokenKey", CACHE_NAME);
    }

    @Test
    void signUp_createsUserAndStoresRefreshTokenInCache() {
        when(userRepository.existsByEmail("alice@example.com")).thenReturn(false);
        when(userRepository.existsByName("alice")).thenReturn(false);
        when(userRepository.save(any(User.class))).thenAnswer(inv -> {
            User u = inv.getArgument(0);
            u.setId(1L);
            return u;
        });
        when(cacheManager.getCache(CACHE_NAME)).thenReturn(refreshTokenCache);

        TokenResponse tokens = authenticationService.signUp("alice@example.com", "secret123", "alice");

        assertNotNull(tokens.getAccessToken());
        assertNotNull(tokens.getRefreshToken());
        assertEquals(tokens.getRefreshToken(), refreshTokenCache.get("1", String.class));
    }

    @Test
    void signUp_duplicateEmail_throwsUserAlreadyExistsException() {
        when(userRepository.existsByEmail("alice@example.com")).thenReturn(true);

        assertThrows(UserAlreadyExistsException.class,
                () -> authenticationService.signUp("alice@example.com", "secret123", "alice"));
    }

    @Test
    void login_wrongPassword_throwsBadCredentialsException() {
        User user = User.builder()
                .id(1L)
                .name("alice")
                .email("alice@example.com")
                .password(passwordEncoder.encode("correct-password"))
                .build();
        when(userRepository.findByEmail("alice@example.com")).thenReturn(Optional.of(user));

        assertThrows(BadCredentialsException.class,
                () -> authenticationService.login("alice@example.com", "wrong-password"));
    }

    @Test
    void refreshToken_rotatesTokenAndRejectsReusedToken() {
        User user = User.builder()
                .id(7L)
                .name("bob")
                .email("bob@example.com")
                .password(passwordEncoder.encode("secret123"))
                .build();
        when(userRepository.findByEmail("bob@example.com")).thenReturn(Optional.of(user));
        when(userRepository.findById(7L)).thenReturn(Optional.of(user));
        when(cacheManager.getCache(CACHE_NAME)).thenReturn(refreshTokenCache);

        TokenResponse initialTokens = authenticationService.login("bob@example.com", "secret123");
        TokenResponse rotatedTokens = authenticationService.refreshToken(initialTokens.getRefreshToken());

        assertNotNull(rotatedTokens.getAccessToken());
        assertNotNull(rotatedTokens.getRefreshToken());
        assertEquals(rotatedTokens.getRefreshToken(), refreshTokenCache.get("7", String.class));

        // Reusing the old refresh token must fail and evict the active refresh token
        assertThrows(RefreshTokenInvalidException.class,
                () -> authenticationService.refreshToken(initialTokens.getRefreshToken()));
        assertNull(refreshTokenCache.get("7", String.class));
    }

    @Test
    void refreshToken_withAccessToken_throwsRefreshTokenInvalidException() {
        String accessToken = jwtService.generateAccessToken(1L, java.util.Map.of());

        assertThrows(RefreshTokenInvalidException.class,
                () -> authenticationService.refreshToken(accessToken));
    }

    @Test
    void generateOTP_storesOtpWithTwoMinuteTtl() {
        when(userRepository.existsByEmail("alice@example.com")).thenReturn(true);

        String otp = authenticationService.generateOTP("alice@example.com");

        assertNotNull(otp);
        assertEquals(5, otp.length());
        verify(otpStore).saveOtp("alice@example.com", otp, CachingConfig.OTP_TTL);
    }

    @Test
    void loginWithOTP_validOtp_issuesTokensAndClearsOtpAndRetries() {
        User user = User.builder()
                .id(5L)
                .name("alice")
                .email("alice@example.com")
                .password("encoded")
                .build();
        when(userRepository.findByEmail("alice@example.com")).thenReturn(Optional.of(user));
        when(otpStore.incrementRetryCount("alice@example.com", CachingConfig.RETRY_TTL)).thenReturn(1L);
        when(otpStore.getOtp("alice@example.com")).thenReturn("12345");
        when(cacheManager.getCache(CACHE_NAME)).thenReturn(refreshTokenCache);

        TokenResponse tokens = authenticationService.loginWithOTP("alice@example.com", "12345");

        assertNotNull(tokens.getAccessToken());
        assertNotNull(tokens.getRefreshToken());
        verify(otpStore).clearOtpAndRetries("alice@example.com");
    }

    @Test
    void loginWithOTP_tooManyAttempts_throwsTooManyRequestsException() {
        User user = User.builder().id(5L).name("alice").email("alice@example.com").password("encoded").build();
        when(userRepository.findByEmail("alice@example.com")).thenReturn(Optional.of(user));
        when(otpStore.incrementRetryCount("alice@example.com", CachingConfig.RETRY_TTL)).thenReturn(6L);

        assertThrows(TooManyRequestsException.class,
                () -> authenticationService.loginWithOTP("alice@example.com", "12345"));
    }

    @Test
    void loginWithOTP_wrongOtp_throwsBadOTPException() {
        User user = User.builder().id(5L).name("alice").email("alice@example.com").password("encoded").build();
        when(userRepository.findByEmail("alice@example.com")).thenReturn(Optional.of(user));
        when(otpStore.incrementRetryCount("alice@example.com", CachingConfig.RETRY_TTL)).thenReturn(1L);
        when(otpStore.getOtp("alice@example.com")).thenReturn("99999");

        assertThrows(BadOTPException.class,
                () -> authenticationService.loginWithOTP("alice@example.com", "12345"));
    }
}
