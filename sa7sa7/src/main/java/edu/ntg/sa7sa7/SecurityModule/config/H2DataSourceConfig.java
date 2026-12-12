package edu.ntg.sa7sa7.SecurityModule.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.jdbc.autoconfigure.JdbcConnectionDetails;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Provides an embedded H2 {@link JdbcConnectionDetails} bean when {@code app.h2.enabled=true},
 * allowing local development without a PostgreSQL server or Docker.
 */
@Configuration
@ConditionalOnProperty(name = "app.h2.enabled", havingValue = "true")
public class H2DataSourceConfig {

    @Value("${app.h2.url:jdbc:h2:mem:sa7sa7;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH;DB_CLOSE_DELAY=-1}")
    private String url;

    @Value("${app.h2.username:sa}")
    private String username;

    @Value("${app.h2.password:}")
    private String password;

    @Bean
    public JdbcConnectionDetails h2JdbcConnectionDetails() {
        return new JdbcConnectionDetails() {
            @Override
            public String getUsername() {
                return username;
            }

            @Override
            public String getPassword() {
                return password;
            }

            @Override
            public String getJdbcUrl() {
                return url;
            }

            @Override
            public String getDriverClassName() {
                return "org.h2.Driver";
            }
        };
    }
}
