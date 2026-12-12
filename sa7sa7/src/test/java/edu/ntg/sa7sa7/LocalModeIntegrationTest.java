package edu.ntg.sa7sa7;

import edu.ntg.sa7sa7.SecurityModule.config.TtlInMemoryCache;
import edu.ntg.sa7sa7.SecurityModule.dto.response.TokenResponse;
import edu.ntg.sa7sa7.SecurityModule.repository.UserRepository;
import edu.ntg.sa7sa7.SecurityModule.service.AuthenticationService;
import edu.ntg.sa7sa7.SecurityModule.service.OtpStore;
import edu.ntg.sa7sa7.SecurityModule.service.impl.InMemoryOtpStore;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.cache.CacheManager;

import javax.sql.DataSource;
import java.sql.Connection;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest(properties = {
        "spring.datasource.url=jdbc:postgresql://localhost:5432/nonexistent"
})
class LocalModeIntegrationTest {

    @Autowired
    private AuthenticationService authenticationService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private OtpStore otpStore;

    @Autowired
    private CacheManager cacheManager;

    @Autowired
    private DataSource dataSource;

    @Test
    void localSwitchesUseInMemoryCacheAndH2_andAuthFlowWorksEndToEnd() throws Exception {
        assertInstanceOf(InMemoryOtpStore.class, otpStore);
        assertInstanceOf(TtlInMemoryCache.class, cacheManager.getCache("refresh_token"));

        try (Connection connection = dataSource.getConnection()) {
            String jdbcUrl = connection.getMetaData().getURL();
            assertTrue(jdbcUrl.startsWith("jdbc:h2:"), "Expected H2 JDBC URL, got: " + jdbcUrl);
        }

        TokenResponse signUpTokens = authenticationService.signUp("peer@example.com", "secret123", "peer");
        assertNotNull(signUpTokens.getAccessToken());
        assertNotNull(signUpTokens.getRefreshToken());
        assertTrue(userRepository.existsByEmail("peer@example.com"));

        TokenResponse loginTokens = authenticationService.login("peer@example.com", "secret123");
        assertNotNull(loginTokens.getAccessToken());

        String otp = authenticationService.generateOTP("peer@example.com");
        assertEquals(5, otp.length());

        TokenResponse otpTokens = authenticationService.loginWithOTP("peer@example.com", otp);
        assertNotNull(otpTokens.getRefreshToken());

        TokenResponse refreshed = authenticationService.refreshToken(otpTokens.getRefreshToken());
        assertNotNull(refreshed.getAccessToken());
        assertNotNull(refreshed.getRefreshToken());
    }
}
