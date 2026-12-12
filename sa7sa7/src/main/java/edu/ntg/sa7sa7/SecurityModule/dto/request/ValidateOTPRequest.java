package edu.ntg.sa7sa7.SecurityModule.dto.request;

import com.fasterxml.jackson.annotation.JsonAlias;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@AllArgsConstructor
@NoArgsConstructor
@Data
public class ValidateOTPRequest {

    @JsonAlias("OTP")
    @NotNull(message = "OTP field is required")
    @NotBlank(message = "OTP field is required")
    @Size(min = 5, max = 5, message = "OTP must be 5 characters exactly")
    private String otp;

    @NotNull(message = "Email is required")
    @NotBlank(message = "Email is required")
    @Email(message = "Please enter a valid email address.")
    private String email;
}
