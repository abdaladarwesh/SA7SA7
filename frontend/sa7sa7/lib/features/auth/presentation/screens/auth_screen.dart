import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../providers/auth_provider.dart';

/// Authentication screen matching the SA7SA7 Login & Create Account design.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authProvider,
  });

  final AuthProvider authProvider;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const String _loginAsset = 'assets/images/login icon.png';
  static const String _signupAsset = 'assets/images/signup icon.png';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    if (_isSignUp) {
      await widget.authProvider.signUp(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      await widget.authProvider.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  void _toggleMode() {
    widget.authProvider.clearError();
    setState(() {
      _isSignUp = !_isSignUp;
      _formKey.currentState?.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authProvider,
      builder: (context, _) {
        final isLoading = widget.authProvider.isLoading;
        final errorMessage = widget.authProvider.errorMessage;

        return Scaffold(
          backgroundColor: AppColors.bgPage,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxl,
                  vertical: AppSpacing.xl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Image.asset(
                            _isSignUp ? _signupAsset : _loginAsset,
                            height: _isSignUp ? 124 : 116,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox(height: 116),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          _isSignUp ? 'Create Account' : 'Login',
                          textAlign: TextAlign.center,
                          style: AppTypography.headingH1.copyWith(
                            color: AppColors.purple900,
                            fontWeight: FontWeight.w800,
                            fontSize: 28,
                          ),
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Sign up to get started',
                            textAlign: TextAlign.center,
                            style: AppTypography.labelLarge.copyWith(
                              color: const Color(0xFF6B626E),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        if (errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.statusError.withValues(alpha: 0.1),
                              borderRadius: AppRadius.borderMd,
                              border: Border.all(
                                color: AppColors.statusError,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              errorMessage,
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.statusError,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        if (_isSignUp) ...[
                          _AuthTextField(
                            label: 'Full Name',
                            hintText: 'Enter your full name',
                            icon: Icons.person_outline,
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Name is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        _AuthTextField(
                          label: 'Email',
                          hintText: 'name@example.com',
                          icon: Icons.mail_outline,
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return 'Email is required';
                            }
                            if (!trimmed.contains('@') || !trimmed.contains('.')) {
                              return 'Please enter a valid email address.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _AuthTextField(
                          label: 'Password',
                          hintText: 'Create a password',
                          icon: Icons.lock_outline,
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: _isSignUp
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onFieldSubmitted:
                              _isSignUp ? null : (_) => isLoading ? null : _submit(),
                          helperText: _isSignUp ? 'At least 8 characters' : null,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: const Color(0xFF6B626E),
                              size: 20,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Password is required';
                            }
                            final minLength = _isSignUp ? 8 : 6;
                            if (value.length < minLength) {
                              return 'Password should be at least $minLength characters';
                            }
                            return null;
                          },
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: AppSpacing.md),
                          _AuthTextField(
                            label: 'Confirm Password',
                            hintText: 'Re-enter your password',
                            icon: Icons.lock_outline,
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => isLoading ? null : _submit(),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword = !_obscureConfirmPassword;
                                });
                              },
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: const Color(0xFF6B626E),
                                size: 20,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please confirm your password';
                              }
                              if (value != _passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xxl),
                        _AuthPrimaryButton(
                          label: _isSignUp ? 'Create Account' : 'Login',
                          isLoading: isLoading,
                          onPressed: isLoading ? null : _submit,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              _isSignUp
                                  ? 'Already have an account? '
                                  : 'Don’t have an account? ',
                              style: AppTypography.labelMedium.copyWith(
                                color: const Color(0xFF6B626E),
                                fontSize: 13,
                              ),
                            ),
                            GestureDetector(
                              onTap: isLoading ? null : _toggleMode,
                              child: Text(
                                _isSignUp ? 'Login' : 'Create Account',
                                style: AppTypography.labelMedium.copyWith(
                                  color: AppColors.purple700,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                  decorationColor: AppColors.purple700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'By signing up you agree to our Terms and Privacy Policy',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySmall.copyWith(
                              color: const Color(0xFF8A818D),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AuthTextField extends StatefulWidget {
  const _AuthTextField({
    required this.label,
    required this.hintText,
    required this.icon,
    required this.controller,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onFieldSubmitted,
    this.helperText,
    this.suffixIcon,
    this.validator,
  });

  final String label;
  final String hintText;
  final IconData icon;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final String? helperText;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;

  @override
  State<_AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<_AuthTextField> {
  final FocusNode _focusNode = FocusNode();
  bool _hasFocus = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() {
        _hasFocus = _focusNode.hasFocus;
      });
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null && _errorText!.isNotEmpty;
    final borderColor = hasError
        ? AppColors.statusError
        : _hasFocus
            ? AppColors.purple700
            : AppColors.purple900;
    final iconColor = hasError
        ? AppColors.statusError
        : _hasFocus
            ? AppColors.purple700
            : const Color(0xFF6B626E);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTypography.labelMedium.copyWith(
            color: AppColors.purple900,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        FormField<String>(
          initialValue: widget.controller.text,
          validator: (value) {
            final error = widget.validator?.call(widget.controller.text);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _errorText != error) {
                setState(() => _errorText = error);
              }
            });
            return error;
          },
          builder: (field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: borderColor,
                      width: _hasFocus ? 2.5 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: borderColor,
                        offset: const Offset(1.5, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: TextField(
                      focusNode: _focusNode,
                      controller: widget.controller,
                      obscureText: widget.obscureText,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      onSubmitted: widget.onFieldSubmitted,
                      onChanged: (value) {
                        field.didChange(value);
                        if (_errorText != null) {
                          final nextError = widget.validator?.call(value);
                          setState(() => _errorText = nextError);
                        }
                      },
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.purple900,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                        hintText: widget.hintText,
                        hintStyle: AppTypography.bodyLarge.copyWith(
                          color: const Color(0xFF9C939E),
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          widget.icon,
                          color: iconColor,
                          size: 20,
                        ),
                        suffixIcon: widget.suffixIcon,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: 15,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                if (hasError) ...[
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      _errorText!,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.statusError,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ] else if (widget.helperText != null) ...[
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      widget.helperText!,
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF6B626E),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AuthPrimaryButton extends StatelessWidget {
  const _AuthPrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.purple900,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: AppColors.purple700,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(
            color: AppColors.purple900,
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 52,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      label,
                      style: AppTypography.titleLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
