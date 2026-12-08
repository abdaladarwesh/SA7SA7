package edu.ntg.sa7sa7.SecurityModule.service;

import edu.ntg.sa7sa7.SecurityModule.dto.response.TokenResponse;
import edu.ntg.sa7sa7.SecurityModule.entity.User;

public interface AuthenticationService {

    TokenResponse login(String email, String password);

    TokenResponse signUp(String email, String password, String name);

    User getUserDetails();

    TokenResponse refreshToken(String refreshToken);

    String generateOTP(String email);

    TokenResponse loginWithOTP(String email, String OTP);
}
