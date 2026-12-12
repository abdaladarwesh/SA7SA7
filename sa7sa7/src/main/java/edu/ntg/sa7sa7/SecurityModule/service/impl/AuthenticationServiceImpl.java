package edu.ntg.sa7sa7.SecurityModule.service.impl;

import edu.ntg.sa7sa7.SecurityModule.config.CachingConfig;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TokenResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;
import edu.ntg.sa7sa7.SecurityModule.exception.BadOTPException;
import edu.ntg.sa7sa7.SecurityModule.exception.RefreshTokenInvalidException;
import edu.ntg.sa7sa7.SecurityModule.exception.TooManyRequestsException;
import edu.ntg.sa7sa7.SecurityModule.exception.UserAlreadyExistsException;
import edu.ntg.sa7sa7.SecurityModule.exception.UserNotFoundException;
import edu.ntg.sa7sa7.SecurityModule.repository.UserRepository;
import edu.ntg.sa7sa7.SecurityModule.security.CustomUserDetails;
import edu.ntg.sa7sa7.SecurityModule.service.AuthenticationService;
import edu.ntg.sa7sa7.SecurityModule.service.JwtService;
import edu.ntg.sa7sa7.SecurityModule.service.OtpStore;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.cache.Cache;
import org.springframework.cache.CacheManager;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.security.SecureRandom;
import java.util.HashMap;

@RequiredArgsConstructor
@Service
@Slf4j
public class AuthenticationServiceImpl implements AuthenticationService {

    private final UserRepository userRepository;
    private final JwtService jwtService;
    private final PasswordEncoder passwordEncoder;
    private final CacheManager cacheManager;
    private final OtpStore otpStore;
    private final SecureRandom secureRandom = new SecureRandom();

    @Value("${jwt.refresh_token_value}")
    private String refreshTokenKey;

    @Override
    public TokenResponse login(String email, String password) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new UserNotFoundException(email));
        if (!passwordEncoder.matches(password, user.getPassword())) {
            throw new BadCredentialsException("Invalid username or password");
        }

        return issueAndStoreTokens(user);
    }

    @Override
    public TokenResponse signUp(String email, String password, String name) {
        if (userRepository.existsByEmail(email)) {
            throw new UserAlreadyExistsException("User with email " + email + " already exists");
        }

        if (userRepository.existsByName(name)) {
            throw new UserAlreadyExistsException("User with username " + name + " already exists");
        }

        User user = User.builder()
                .name(name)
                .email(email)
                .password(passwordEncoder.encode(password))
                .build();
        User savedUser = userRepository.save(user);

        return issueAndStoreTokens(savedUser);
    }

    @Override
    @PreAuthorize("isAuthenticated()")
    public User getUserDetails() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication != null && authentication.getPrincipal() instanceof CustomUserDetails userDetails) {
            return userDetails.getUser();
        }
        throw new AccessDeniedException("Access denied please login and try again");
    }

    @Override
    public TokenResponse refreshToken(String refreshToken) {
        if (refreshToken == null || !jwtService.isRefreshToken(refreshToken)) {
            throw new RefreshTokenInvalidException("Invalid or expired refresh token please login again.");
        }

        User user = getUserFromToken(refreshToken);
        Cache cache = getRefreshTokenCache();
        String cacheKey = user.getId().toString();

        String cachedRefreshToken = cache.get(cacheKey, String.class);
        if (cachedRefreshToken == null || !cachedRefreshToken.equals(refreshToken)) {
            cache.evict(cacheKey);
            throw new RefreshTokenInvalidException("Invalid or expired refresh token please login again.");
        }

        cache.evict(cacheKey);

        return issueAndStoreTokens(user);
    }

    @Override
    public String generateOTP(String email) {
        if (!userRepository.existsByEmail(email)) {
            throw new UserNotFoundException("User with email " + email + " is not found");
        }

        String otp = generateOtp(5);
        otpStore.saveOtp(email, otp, CachingConfig.OTP_TTL);
        return otp;
    }

    @Override
    public TokenResponse loginWithOTP(String email, String otp) {
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new UserNotFoundException(email));

        if (!validateOTP(email, otp)) {
            throw new BadOTPException();
        }

        return issueAndStoreTokens(user);
    }

    private TokenResponse issueAndStoreTokens(User user) {
        String accessToken = jwtService.generateAccessToken(user.getId(), new HashMap<>());
        String refreshToken = jwtService.generateRefreshToken(user.getId(), new HashMap<>());
        storeRefreshToken(user.getId(), refreshToken);

        return TokenResponse.builder()
                .accessToken(accessToken)
                .refreshToken(refreshToken)
                .build();
    }

    private Cache getRefreshTokenCache() {
        Cache cache = cacheManager.getCache(refreshTokenKey);
        if (cache == null) {
            throw new IllegalStateException("Refresh token cache '" + refreshTokenKey + "' is not configured");
        }
        return cache;
    }

    private void storeRefreshToken(Long userId, String refreshToken) {
        getRefreshTokenCache().put(userId.toString(), refreshToken);
    }

    private boolean validateOTP(String email, String otp) {
        long numberOfTry = otpStore.incrementRetryCount(email, CachingConfig.RETRY_TTL);
        if (numberOfTry > 5) {
            throw new TooManyRequestsException();
        }

        String cachedOTP = otpStore.getOtp(email);
        if (cachedOTP == null) {
            return false;
        }

        log.debug("Validating OTP for user {}", email);
        if (!cachedOTP.equals(otp)) {
            return false;
        }

        otpStore.clearOtpAndRetries(email);
        return true;
    }

    private String generateOtp(int length) {
        StringBuilder otp = new StringBuilder(length);
        for (int i = 0; i < length; i++) {
            int digit = secureRandom.nextInt(10);
            otp.append(digit);
        }
        return otp.toString();
    }

    private User getUserFromToken(String token) {
        String stringUserId = jwtService.extractSubject(token);
        if (stringUserId == null) {
            throw new RefreshTokenInvalidException("Invalid token format.");
        }

        long id;
        try {
            id = Long.parseLong(stringUserId);
        } catch (NumberFormatException ex) {
            throw new RefreshTokenInvalidException("Invalid token subject format.");
        }

        return userRepository.findById(id)
                .orElseThrow(() -> new UserNotFoundException("User with id " + id + " is not found"));
    }
}
