import 'package:final_event/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/config/theme.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'dart:async';

import '../../models/user_role.dart';
import '../../widgets/common/custome_dropdropdown_selector.dart';
import '../../utils/safe_context.dart';

// Stateless widget for header section - reduces rebuilds
class _HeaderSection extends StatelessWidget {
  const _HeaderSection();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Join Successino',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          Text(
            'Create Your Account',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// Individual field widgets for better performance
class _NameField extends StatelessWidget {
  final TextEditingController controller;
  final bool isValid;
  final bool showValidation;
  final VoidCallback onChanged;
  final VoidCallback onFocus;
  final Color primaryColor;

  const _NameField({
    required this.controller,
    required this.isValid,
    required this.showValidation,
    required this.onChanged,
    required this.onFocus,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Full Legal Name',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Focus(
          onFocusChange: (hasFocus) {
            if (hasFocus) onFocus();
          },
          child: TextFormField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            autovalidateMode: AutovalidateMode.disabled,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Enter your full name',
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 16,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 15,
                horizontal: 0,
              ),
              border: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: primaryColor),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Full name is required';
              }
              if (value.trim().length < 2) {
                return 'Name must be at least 2 characters';
              }
              if (value.trim().length > 50) {
                return 'Name cannot exceed 50 characters';
              }
              if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value.trim())) {
                return 'Name can only contain letters and spaces';
              }
              return null;
            },
            onChanged: (_) => onChanged(),
          ),
        ),
        
        if (showValidation && controller.text.isNotEmpty)
          _buildSimpleValidationIndicator(isValid, 'Name is valid'),
      ],
    );
  }

  Widget _buildSimpleValidationIndicator(bool isValid, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.error,
            color: isValid ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            message,
            style: TextStyle(
              color: isValid ? Colors.green : Colors.red,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmailField extends StatelessWidget {
  final TextEditingController controller;
  final bool isValid;
  final bool showValidation;
  final VoidCallback onChanged;
  final VoidCallback onFocus;
  final Color primaryColor;

  const _EmailField({
    required this.controller,
    required this.isValid,
    required this.showValidation,
    required this.onChanged,
    required this.onFocus,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Email Address',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Focus(
          onFocusChange: (hasFocus) {
            if (hasFocus) onFocus();
          },
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            autovalidateMode: AutovalidateMode.disabled,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Enter your email address',
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 16,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 15,
                horizontal: 0,
              ),
              border: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: primaryColor),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email address is required';
              }
              if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(value.trim())) {
                return 'Please enter a valid email address';
              }
              if (value.trim().length > 100) {
                return 'Email address cannot exceed 100 characters';
              }
              return null;
            },
            onChanged: (_) => onChanged(),
          ),
        ),
        
        if (showValidation && controller.text.isNotEmpty)
          _buildSimpleValidationIndicator(isValid, 'Email is valid'),
      ],
    );
  }

  Widget _buildSimpleValidationIndicator(bool isValid, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.error,
            color: isValid ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            message,
            style: TextStyle(
              color: isValid ? Colors.green : Colors.red,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool isValid;
  final bool showValidation;
  final bool obscureText;
  final VoidCallback onChanged;
  final VoidCallback onFocus;
  final VoidCallback onVisibilityChanged;
  final Color primaryColor;

  const _PasswordField({
    required this.controller,
    required this.isValid,
    required this.showValidation,
    required this.obscureText,
    required this.onChanged,
    required this.onFocus,
    required this.onVisibilityChanged,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Password',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Focus(
          onFocusChange: (hasFocus) {
            if (hasFocus) onFocus();
          },
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            autovalidateMode: AutovalidateMode.disabled,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Create your password',
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 16,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 15,
                horizontal: 0,
              ),
              border: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: primaryColor),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: Colors.grey[400],
                ),
                onPressed: onVisibilityChanged,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Password is required';
              }
              if (value.length < 8) {
                return 'Password must be at least 8 characters';
              }
              if (value.length > 128) {
                return 'Password cannot exceed 128 characters';
              }
              if (!RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)').hasMatch(value)) {
                return 'Password must contain uppercase, lowercase, and numbers';
              }
              return null;
            },
            onChanged: (_) => onChanged(),
          ),
        ),
        
        if (showValidation && controller.text.isNotEmpty)
          _buildSimpleValidationIndicator(isValid, 'Password meets requirements'),
      ],
    );
  }

  Widget _buildSimpleValidationIndicator(bool isValid, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.error,
            color: isValid ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            message,
            style: TextStyle(
              color: isValid ? Colors.green : Colors.red,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmPasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool isValid;
  final bool showValidation;
  final bool obscureText;
  final VoidCallback onChanged;
  final VoidCallback onFocus;
  final VoidCallback onVisibilityChanged;
  final Color primaryColor;

  const _ConfirmPasswordField({
    required this.controller,
    required this.isValid,
    required this.showValidation,
    required this.obscureText,
    required this.onChanged,
    required this.onFocus,
    required this.onVisibilityChanged,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Confirm Password',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Focus(
          onFocusChange: (hasFocus) {
            if (hasFocus) onFocus();
          },
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            autovalidateMode: AutovalidateMode.disabled,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Confirm your password',
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 16,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 15,
                horizontal: 0,
              ),
              border: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: primaryColor),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: Colors.grey[400],
                ),
                onPressed: onVisibilityChanged,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please confirm your password';
              }
              if (value != controller.text) {
                return 'Passwords do not match';
              }
              return null;
            },
            onChanged: (_) => onChanged(),
          ),
        ),
        
        if (showValidation && controller.text.isNotEmpty)
          _buildSimpleValidationIndicator(isValid, 'Passwords match'),
      ],
    );
  }

  Widget _buildSimpleValidationIndicator(bool isValid, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.error,
            color: isValid ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            message,
            style: TextStyle(
              color: isValid ? Colors.green : Colors.red,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final PhoneNumber phoneNumber;
  final bool isValid;
  final bool showValidation;
  final Function(PhoneNumber) onChanged;
  final VoidCallback onFocus;
  final Color primaryColor;

  const _PhoneField({
    required this.controller,
    required this.phoneNumber,
    required this.isValid,
    required this.showValidation,
    required this.onChanged,
    required this.onFocus,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Phone Number',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Focus(
          onFocusChange: (hasFocus) {
            if (hasFocus) onFocus();
          },
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.grey,
                  width: 1,
                ),
              ),
            ),
            child: InternationalPhoneNumberInput(
              onInputChanged: onChanged,
              selectorConfig: SelectorConfig(
                selectorType: PhoneInputSelectorType.DROPDOWN,
                showFlags: true,
                setSelectorButtonAsPrefixIcon: true,
                leadingPadding: 0,
              ),
              ignoreBlank: false,
              autoValidateMode: AutovalidateMode.disabled,
              initialValue: phoneNumber,
              textFieldController: controller,
              textStyle: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
              ),
              inputDecoration: InputDecoration(
                hintText: 'Enter your phone number',
                hintStyle: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 16,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 0,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorStyle: const TextStyle(
                  fontSize: 12,
                  color: Colors.red,
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Phone number is required';
                }
                
                // Check if phone number is provided
                if (phoneNumber.phoneNumber == null || phoneNumber.phoneNumber!.isEmpty) {
                  return 'Please enter your phone number';
                }
                
                // Use simplified validation for performance
                final cleanNumber = phoneNumber.phoneNumber!.replaceAll(RegExp(r'[^\d]'), '');
                if (cleanNumber.length < 8) {
                  return 'Please enter a valid phone number';
                }
                
                return null;
              },
            ),
          ),
        ),
        
        if (showValidation && controller.text.isNotEmpty)
          _buildSimpleValidationIndicator(isValid, 'Phone number is valid'),
      ],
    );
  }

  Widget _buildSimpleValidationIndicator(bool isValid, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.error,
            color: isValid ? Colors.green : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            message,
            style: TextStyle(
              color: isValid ? Colors.green : Colors.red,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  final UserRole selectedRole;
  final Function(UserRole) onChanged;

  const _RoleSelector({
    required this.selectedRole,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Account Type',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        RoleSelector(
          initialValue: selectedRole,
          onChanged: (value) {
            onChanged(value);
          },
        ),
      ],
    );
  }
}

class _RegisterButton extends StatelessWidget {
  final bool isLoading;
  final bool isValid;
  final VoidCallback onPressed;
  final Color primaryColor;

  const _RegisterButton({
    required this.isLoading,
    required this.isValid,
    required this.onPressed,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: isValid 
            ? primaryColor 
            : Colors.grey[400],
        minimumSize: const Size(double.infinity, 55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        elevation: isValid ? 2 : 0,
      ),
      child: isLoading
          ? const SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor:
          AlwaysStoppedAnimation<Color>(
              Colors.white),
        ),
      )
          : Text(
        'Create Account',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: isValid ? Colors.white : Colors.grey[600],
        ),
      ),
    );
  }
}

class _ValidationStatus extends StatelessWidget {
  final bool isValid;
  final bool showValidation;

  const _ValidationStatus({
    required this.isValid,
    required this.showValidation,
  });

  @override
  Widget build(BuildContext context) {
    if (!showValidation) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isValid ? Colors.green[50] : Colors.orange[50],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isValid ? '✓ Form is valid' : 'Please complete all required fields',
        style: TextStyle(
          color: isValid ? Colors.green[700] : Colors.orange[700],
          fontSize: 12,
        ),
      ),
    );
  }
}

class _PhoneFieldPlaceholder extends StatelessWidget {
  final VoidCallback onFocus;
  final Color primaryColor;

  const _PhoneFieldPlaceholder({
    required this.onFocus,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Phone Number',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onFocus,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.grey,
                  width: 1,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child: Row(
                children: [
                  Icon(Icons.phone, color: Colors.grey[400]),
                  const SizedBox(width: 8),
                  Text(
                    'Tap to enter phone number',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SignInLink extends StatelessWidget {
  final VoidCallback onTap;
  final Color primaryColor;

  const _SignInLink({
    required this.onTap,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Already have an account? ',
            style: TextStyle(
              color: Colors.black87,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Text(
              'Sign In',
              style: TextStyle(
                color: primaryColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Stateless widget for main form card - reduces rebuilds
class _MainFormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final TextEditingController phoneController;
  final PhoneNumber phoneNumber;
  final UserRole selectedRole;
  final bool isLoading;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final bool nameValid;
  final bool emailValid;
  final bool passwordValid;
  final bool confirmPasswordValid;
  final bool phoneValid;
  final bool showValidationErrors;
  final bool phoneFieldLoaded;
  final VoidCallback onNameChanged;
  final VoidCallback onEmailChanged;
  final VoidCallback onPasswordChanged;
  final VoidCallback onConfirmPasswordChanged;
  final Function(PhoneNumber) onPhoneChanged;
  final Function(UserRole) onRoleChanged;
  final Function(bool) onPasswordVisibilityChanged;
  final VoidCallback onRegister;
  final VoidCallback onPhoneFieldFocus;
  final VoidCallback onFieldFocus;
  final Color primaryColor;

  const _MainFormCard({
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.phoneController,
    required this.phoneNumber,
    required this.selectedRole,
    required this.isLoading,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.nameValid,
    required this.emailValid,
    required this.passwordValid,
    required this.confirmPasswordValid,
    required this.phoneValid,
    required this.showValidationErrors,
    required this.phoneFieldLoaded,
    required this.onNameChanged,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onConfirmPasswordChanged,
    required this.onPhoneChanged,
    required this.onRoleChanged,
    required this.onPasswordVisibilityChanged,
    required this.onRegister,
    required this.onPhoneFieldFocus,
    required this.onFieldFocus,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Form fields - optimized
              _NameField(
                controller: nameController,
                isValid: nameValid,
                showValidation: showValidationErrors,
                onChanged: onNameChanged,
                onFocus: onFieldFocus,
                primaryColor: primaryColor,
              ),
              const SizedBox(height: 25),
              _EmailField(
                controller: emailController,
                isValid: emailValid,
                showValidation: showValidationErrors,
                onChanged: onEmailChanged,
                onFocus: onFieldFocus,
                primaryColor: primaryColor,
              ),
              const SizedBox(height: 25),
              _PasswordField(
                controller: passwordController,
                isValid: passwordValid,
                showValidation: showValidationErrors,
                obscureText: obscurePassword,
                onChanged: onPasswordChanged,
                onFocus: onFieldFocus,
                onVisibilityChanged: () => onPasswordVisibilityChanged(true),
                primaryColor: primaryColor,
              ),
              const SizedBox(height: 25),
              _ConfirmPasswordField(
                controller: confirmPasswordController,
                isValid: confirmPasswordValid,
                showValidation: showValidationErrors,
                obscureText: obscureConfirmPassword,
                onChanged: onConfirmPasswordChanged,
                onFocus: onFieldFocus,
                onVisibilityChanged: () => onPasswordVisibilityChanged(false),
                primaryColor: primaryColor,
              ),
              const SizedBox(height: 25),
              
              // Lazy load phone field
              if (phoneFieldLoaded)
                _PhoneField(
                  controller: phoneController,
                  phoneNumber: phoneNumber,
                  isValid: phoneValid,
                  showValidation: showValidationErrors,
                  onChanged: onPhoneChanged,
                  onFocus: onPhoneFieldFocus,
                  primaryColor: primaryColor,
                )
              else
                _PhoneFieldPlaceholder(
                  onFocus: onPhoneFieldFocus,
                  primaryColor: primaryColor,
                ),
              
              const SizedBox(height: 25),
              _RoleSelector(
                selectedRole: selectedRole,
                onChanged: onRoleChanged,
              ),
              const SizedBox(height: 32),
              _RegisterButton(
                isLoading: isLoading,
                isValid: nameValid && emailValid && passwordValid && confirmPasswordValid && phoneValid,
                onPressed: onRegister,
                primaryColor: primaryColor,
              ),
              const SizedBox(height: 16),
              _ValidationStatus(
                isValid: nameValid && emailValid && passwordValid && confirmPasswordValid && phoneValid,
                showValidation: showValidationErrors,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  PhoneNumber _phoneNumber = PhoneNumber(isoCode: 'IT');
  String _selectedCountryCode = 'IT';
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isNavigating = false;
  UserRole selectedRole = UserRole.client;

  // Validation state management - optimized for performance
  bool _nameValid = false;
  bool _emailValid = false;
  bool _passwordValid = false;
  bool _confirmPasswordValid = false;
  bool _phoneValid = false;
  bool _showValidationErrors = false;
  
  // Performance optimizations
  bool _phoneFieldLoaded = false; // Lazy load phone field
  bool _listenersInitialized = false; // Lazy load listeners
  Timer? _validationTimer; // Debounced validation

  @override
  void initState() {
    super.initState();
    _selectedCountryCode = 'IT';
    _phoneNumber = PhoneNumber(isoCode: 'IT', phoneNumber: '');
    
    // Don't initialize listeners immediately - wait for field focus
  }

  // Lazy initialize listeners only when first field is focused
  void _initializeListenersIfNeeded() {
    if (_listenersInitialized) return;
    
    _listenersInitialized = true;
    _nameController.addListener(_onNameChanged);
    _emailController.addListener(_onNameChanged);
    _passwordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onConfirmPasswordChanged);
  }

  // Debounced validation methods (250ms delay)
  void _onNameChanged() {
    _validationTimer?.cancel();
    _validationTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        final name = _nameController.text.trim();
        final wasValid = _nameValid;
        _nameValid = name.length >= 2 && RegExp(r'^[a-zA-Z\s]+$').hasMatch(name);
        
        if (wasValid != _nameValid) {
          setState(() {});
        }
      }
    });
  }

  void _onEmailChanged() {
    _validationTimer?.cancel();
    _validationTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        final email = _emailController.text.trim();
        final wasValid = _emailValid;
        _emailValid = email.contains('@') && email.contains('.') && email.length <= 100;
        
        if (wasValid != _emailValid) {
          setState(() {});
        }
      }
    });
  }

  void _onPasswordChanged() {
    _validationTimer?.cancel();
    _validationTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        final password = _passwordController.text;
        final wasValid = _passwordValid;
        _passwordValid = password.length >= 8;
        
        if (wasValid != _passwordValid) {
          setState(() {});
        }
      }
    });
  }

  void _onConfirmPasswordChanged() {
    _validationTimer?.cancel();
    _validationTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        final confirmPassword = _confirmPasswordController.text;
        final password = _passwordController.text;
        final wasValid = _confirmPasswordValid;
        _confirmPasswordValid = confirmPassword.isNotEmpty && confirmPassword == password;
        
        if (wasValid != _confirmPasswordValid) {
          setState(() {});
        }
      }
    });
  }

  // Ultra-optimized validation method with minimal computation
  bool _isFormValid() {
    return _nameValid && _emailValid && _passwordValid && _confirmPasswordValid && _phoneValid;
  }

  // Simplified phone validation - only validate when needed
  void _onPhoneChanged(PhoneNumber number) {
    setState(() {
      _phoneNumber = number;
    });
    
    // Simple phone validation for performance
    final phone = number.phoneNumber ?? '';
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    final wasValid = _phoneValid;
    _phoneValid = cleanPhone.length >= 8;
    
    if (wasValid != _phoneValid && mounted) {
      setState(() {});
    }
  }

  // Remove complex validation methods that cause performance issues
  bool _isValidPhoneNumber(String number, String countryCode) {
    // Simplified validation for performance
    final cleanNumber = number.replaceAll(RegExp(r'[^\d]'), '');
    return cleanNumber.length >= 8;
  }

  @override
  void dispose() {
    // Remove listeners to prevent memory leaks
    if (_listenersInitialized) {
      _nameController.removeListener(_onNameChanged);
      _emailController.removeListener(_onNameChanged);
      _passwordController.removeListener(_onPasswordChanged);
      _confirmPasswordController.removeListener(_onConfirmPasswordChanged);
    }
    
    // Cancel validation timer
    _validationTimer?.cancel();
    
    // Cancel any pending navigation operations
    _isNavigating = false;
    
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Enhanced: Method to format phone number for storage
  String _formatPhoneNumberForStorage() {
    if (_phoneNumber.phoneNumber == null || _phoneNumber.phoneNumber!.isEmpty) {
      return '';
    }
    
    // Remove any formatting and return clean number
    final cleanNumber = _phoneNumber.phoneNumber!.replaceAll(RegExp(r'[^\d]'), '');
    
    // If the number doesn't start with country code, add it
    if (_phoneNumber.isoCode != null && !cleanNumber.startsWith(_getCountryCode(_phoneNumber.isoCode!))) {
      return '+${_getCountryCode(_phoneNumber.isoCode!)}$cleanNumber';
    }
    
    return '+$cleanNumber';
  }

  // Enhanced: Helper method to get country code
  String _getCountryCode(String isoCode) {
    final countryCodes = {
      'IT': '39', // Italy
      'US': '1',  // United States
      'GB': '44', // United Kingdom
      'DE': '49', // Germany
      'FR': '33', // France
      'ES': '34', // Spain
      'PT': '351', // Portugal
      'RO': '40', // Romania
      'AU': '61', // Australia
      'CA': '1',  // Canada
      'JP': '81', // Japan
      'CN': '86', // China
      'IN': '91', // India
      'BR': '55', // Brazil
      'MX': '52', // Mexico
    };
    
    return countryCodes[isoCode.toUpperCase()] ?? '';
  }

  Future<void> _register() async {
    // Show validation errors only when form is submitted
      setState(() {
      _showValidationErrors = true;
      });

    if (!_formKey.currentState!.validate()) return;

    // Prevent multiple registration attempts
    if (_isLoading || _isNavigating) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProviderAuth>();

      // Wait for Firebase to initialize if it hasn't already
      if (!authProvider.isInitialized) {
        await Future.delayed(
            const Duration(seconds: 1)); // Give time for initialization
        if (!authProvider.isInitialized) {
          throw Exception('Firebase is not initialized. Please try again.');
        }
      }

      // Format phone number for storage
      final formattedPhoneNumber = _formatPhoneNumberForStorage();

      // Create the user account
      final userCredential = await authProvider.registerWithEmailAndPassword(
        _emailController.text.trim(),
        _passwordController.text.trim(),
        _nameController.text.trim().split(' ').first,
        _nameController.text.trim().split(' ').length > 1
            ? _nameController.text.trim().split(' ').sublist(1).join(' ')
            : '',
        selectedRole,
        formattedPhoneNumber,
      );

      // Update user profile with phone number directly
      await authProvider.updateUserPhoneNumber(
        userCredential.user!.uid,
        formattedPhoneNumber,
      );

      if (mounted) {
        // Show success message using SafeContext
        SafeContext.safeShowSnackBar(
          context,
          'Account created successfully! Welcome to Successino!',
        );

        // Navigate to the appropriate dashboard based on role
        String route = AppRoutes.events;
        switch (selectedRole) {
          case UserRole.admin:
            route = AppRoutes.adminDashboard;
            break;
          case UserRole.serviceProvider:
            route = AppRoutes.artistDashboard;
            break;
          case UserRole.client:
            route = AppRoutes.artistDashboard;
            break;
        }

        // Use safe navigation method
        _safeNavigateToDashboard(route);
      }
    } catch (e) {
      if (mounted) {
        SafeContext.safeShowSnackBar(
          context,
          'Registration failed: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Enhanced: Safe navigation method using SafeContext with error handling and debouncing
  void _safeNavigateBack() {
    // Prevent multiple rapid presses
    if (_isNavigating) return;
    
    setState(() {
      _isNavigating = true;
    });
    
    try {
      final safeContext = SafeContext.of(context);
      if (Navigator.canPop(context)) {
        safeContext.pop();
      } else {
        // If we can't pop, navigate to a safe route
        safeContext.navigateToNamedAndClear(AppRoutes.login);
      }
    } catch (e) {
      // Fallback: try direct navigation if SafeContext fails
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      } else if (mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.login);
      }
    } finally {
      // Reset navigation state after a delay to allow navigation to complete
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _isNavigating = false;
          });
        }
      });
    }
  }

  // Enhanced: Safe navigation to dashboard using SafeContext with error handling
  void _safeNavigateToDashboard(String route) {
    try {
      final safeContext = SafeContext.of(context);
      safeContext.navigateToNamedAndClear(route);
    } catch (e) {
      // Fallback: try direct navigation if SafeContext fails
      if (mounted) {
        try {
          Navigator.pushNamedAndRemoveUntil(
            context,
            route,
            (route) => false,
          );
        } catch (e2) {
          // Final fallback to login
          if (mounted) {
            Navigator.pushReplacementNamed(context, AppRoutes.login);
          }
        }
      }
    }
  }

  // Enhanced: Safe navigation to login using SafeContext with error handling
  void _safeNavigateToLogin() {
    try {
      final safeContext = SafeContext.of(context);
      safeContext.navigateToNamedAndClear(AppRoutes.login);
    } catch (e) {
      // Fallback: try direct navigation if SafeContext fails
      if (mounted) {
        try {
          Navigator.pushReplacementNamed(context, AppRoutes.login);
        } catch (e2) {
          // Final fallback
          if (mounted) {
            Navigator.pushNamed(context, AppRoutes.login);
          }
        }
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    // Safety check to prevent building if the widget is being disposed
    if (!mounted) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final screenHeight = MediaQuery.of(context).size.height;
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Gradient background - optimized with const
                                Container(
            height: screenHeight * 0.4,
                                  decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primaryColor, primaryColor],
              ),
            ),
          ),

          // Main content with performance optimizations
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(), // Better scroll performance
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back Button with safety measures - optimized
                    _buildBackButton(),
                    const SizedBox(height: 20),

                    // Header - optimized with const
                    const _HeaderSection(),
                    const SizedBox(height: 8),
                    _buildSubheader(primaryColor),
                    const SizedBox(height: 40),

                    // White Card - optimized
                    _MainFormCard(
                      formKey: _formKey,
                      nameController: _nameController,
                      emailController: _emailController,
                      passwordController: _passwordController,
                      confirmPasswordController: _confirmPasswordController,
                      phoneController: _phoneController,
                      phoneNumber: _phoneNumber,
                      selectedRole: selectedRole,
                      isLoading: _isLoading,
                      obscurePassword: _obscurePassword,
                      obscureConfirmPassword: _obscureConfirmPassword,
                      nameValid: _nameValid,
                      emailValid: _emailValid,
                      passwordValid: _passwordValid,
                      confirmPasswordValid: _confirmPasswordValid,
                      phoneValid: _phoneValid,
                      showValidationErrors: _showValidationErrors,
                      phoneFieldLoaded: _phoneFieldLoaded,
                      onNameChanged: _onNameChanged,
                      onEmailChanged: _onEmailChanged,
                      onPasswordChanged: _onPasswordChanged,
                      onConfirmPasswordChanged: _onConfirmPasswordChanged,
                      onPhoneChanged: _onPhoneChanged,
                      onRoleChanged: (value) => setState(() => selectedRole = value),
                      onPasswordVisibilityChanged: (isPassword) => setState(() {
                        if (isPassword) {
                          _obscurePassword = !_obscurePassword;
                        } else {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        }
                      }),
                      onRegister: _register,
                      onPhoneFieldFocus: () => setState(() => _phoneFieldLoaded = true),
                      onFieldFocus: _initializeListenersIfNeeded,
                      primaryColor: primaryColor,
                    ),

                    // Sign In Link - optimized
                    _SignInLink(
                      onTap: _safeNavigateToLogin,
                      primaryColor: primaryColor,
                                      ),
                                    ],
                                  ),
                                ),
                                        ),
                                      ),
                                    ],
                                  ),
    );
  }

  // Optimized back button widget
  Widget _buildBackButton() {
    return IconButton(
      icon: Icon(
        _isNavigating ? Icons.hourglass_empty : Icons.arrow_back,
        color: _isNavigating ? Colors.white.withOpacity(0.6) : Colors.white,
        size: 28,
      ),
      onPressed: _isNavigating ? null : _safeNavigateBack,
    );
  }

  // Optimized subheader widget
  Widget _buildSubheader(Color primaryColor) {
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Text(
        'Join our community',
                              style: TextStyle(
          color: Colors.white.withOpacity(0.9),
          fontSize: 16,
          height: 1.3,
        ),
      ),
    );
  }
}
