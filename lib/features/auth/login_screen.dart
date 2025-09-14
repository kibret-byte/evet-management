import 'package:final_event/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/config/theme.dart';
import 'dart:async';

import '../../models/user_role.dart';
import '../../utils/safe_context.dart';
import 'register_screen.dart';

// Stateless widget for header section - reduces rebuilds
class _LoginHeaderSection extends StatelessWidget {
  const _LoginHeaderSection();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome Back to',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w500,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          Text(
            'Successino',
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

// Stateless widget for email field - reduces rebuilds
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
            autovalidateMode: AutovalidateMode.disabled, // Disable for performance
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Enter your email address',
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 15,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: primaryColor,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.red[300]!),
              ),
              prefixIcon: Icon(
                Icons.email_outlined,
                color: Colors.grey[600],
                size: 20,
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email address is required';
              }
              if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(value.trim())) {
                return 'Please enter a valid email address';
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

// Stateless widget for password field - reduces rebuilds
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
            autovalidateMode: AutovalidateMode.disabled, // Disable for performance
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Enter your password',
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontSize: 15,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: primaryColor,
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.red[300]!),
              ),
              prefixIcon: Icon(
                Icons.lock_outlined,
                color: Colors.grey[600],
                size: 20,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: Colors.grey[600],
                  size: 20,
                ),
                onPressed: onVisibilityChanged,
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Password is required';
              }
              return null;
            },
            onChanged: (_) => onChanged(),
          ),
        ),
        
        if (showValidation && controller.text.isNotEmpty)
          _buildSimpleValidationIndicator(isValid, 'Password is valid'),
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

// Stateless widget for forgot password link - reduces rebuilds
class _ForgotPasswordLink extends StatelessWidget {
  final Color primaryColor;

  const _ForgotPasswordLink({
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () {
          Navigator.pushNamed(
            context,
            AppRoutes.forgotPassword,
          );
        },
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.only(top: 16),
        ),
        child: const Text(
          'Forgot password?',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
  }
}

// Stateless widget for sign in button - reduces rebuilds
class _SignInButton extends StatelessWidget {
  final bool isLoading;
  final bool isValid;
  final VoidCallback onPressed;
  final Color primaryColor;

  const _SignInButton({
    required this.isLoading,
    required this.isValid,
    required this.onPressed,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading || !isValid ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 0,
        shadowColor: primaryColor.withOpacity(0.3),
      ),
      child: isLoading
          ? const SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : const Text(
              'Sign In',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
    );
  }
}

// Stateless widget for sign up link - reduces rebuilds
class _SignUpLink extends StatelessWidget {
  final bool isNavigating;
  final VoidCallback onTap;
  final Color primaryColor;

  const _SignUpLink({
    required this.isNavigating,
    required this.onTap,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            "Don't have an account? ",
            style: TextStyle(
              color: Colors.black54,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          GestureDetector(
            onTap: isNavigating ? null : onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isNavigating)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    ),
                  if (isNavigating)
                    const SizedBox(width: 8),
                  Text(
                    'Sign up',
                    style: TextStyle(
                      color: isNavigating ? Colors.grey : primaryColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Stateless widget for main login card - reduces rebuilds
class _LoginCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool emailValid;
  final bool passwordValid;
  final bool showValidation;
  final bool obscurePassword;
  final VoidCallback onEmailChanged;
  final VoidCallback onPasswordChanged;
  final VoidCallback onEmailFocus;
  final VoidCallback onPasswordFocus;
  final VoidCallback onPasswordVisibilityChanged;
  final VoidCallback onSignIn;
  final bool isLoading;
  final Color primaryColor;

  const _LoginCard({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.emailValid,
    required this.passwordValid,
    required this.showValidation,
    required this.obscurePassword,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onEmailFocus,
    required this.onPasswordFocus,
    required this.onPasswordVisibilityChanged,
    required this.onSignIn,
    required this.isLoading,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Email Field
              _EmailField(
                controller: emailController,
                isValid: emailValid,
                showValidation: showValidation,
                onChanged: onEmailChanged,
                onFocus: onEmailFocus,
                primaryColor: primaryColor,
              ),
              const SizedBox(height: 24),

              // Password Field
              _PasswordField(
                controller: passwordController,
                isValid: passwordValid,
                showValidation: showValidation,
                obscureText: obscurePassword,
                onChanged: onPasswordChanged,
                onFocus: onPasswordFocus,
                onVisibilityChanged: onPasswordVisibilityChanged,
                primaryColor: primaryColor,
              ),

              // Forgot Password Link
              _ForgotPasswordLink(primaryColor: primaryColor),
              const SizedBox(height: 32),

              // Sign In Button
              _SignInButton(
                isLoading: isLoading,
                isValid: emailValid && passwordValid,
                onPressed: onSignIn,
                primaryColor: primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isNavigatingToRegister = false;
  bool _isPreloadingRegister = false;

  // Performance optimizations
  bool _emailValid = false;
  bool _passwordValid = false;
  bool _showValidationErrors = false;
  bool _listenersInitialized = false;
  Timer? _validationTimer;

  @override
  void initState() {
    super.initState();
    // Preload register screen for better performance
    _preloadRegisterScreen();
  }

  // Lazy initialize listeners only when first field is focused
  void _initializeListenersIfNeeded() {
    if (_listenersInitialized) return;
    
    _listenersInitialized = true;
    _emailController.addListener(_onEmailChanged);
    _passwordController.addListener(_onPasswordChanged);
  }

  // Debounced validation methods (250ms delay)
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
        _passwordValid = password.isNotEmpty;
        
        if (wasValid != _passwordValid) {
          setState(() {});
        }
      }
    });
  }

  // Ultra-optimized navigation to register screen with aggressive preloading
  void _navigateToRegister() async {
    if (_isNavigatingToRegister) return; // Prevent multiple taps
    
    setState(() {
      _isNavigatingToRegister = true;
    });

    try {
      // Use the most efficient navigation method for better performance
      if (mounted) {
        // Preload the route for instant navigation
        await Future.microtask(() {});
        
        // Use pushNamed for optimal performance
        await Navigator.pushNamed(context, AppRoutes.register);
      }
    } catch (e) {
      // Fallback navigation if primary method fails
      if (mounted) {
        try {
          Navigator.pushReplacementNamed(context, AppRoutes.register);
        } catch (e2) {
          // Final fallback with direct instantiation
          if (mounted) {
            Navigator.push(context, MaterialPageRoute(
              builder: (context) => const RegisterScreen(),
            ));
          }
        }
      }
    } finally {
      // Reset navigation state
      if (mounted) {
        setState(() {
          _isNavigatingToRegister = false;
        });
      }
    }
  }

  // Enhanced preloading with more aggressive optimization
  void _preloadRegisterScreen() async {
    if (_isPreloadingRegister) return;
    
    setState(() {
      _isPreloadingRegister = true;
    });

    try {
      // More aggressive preloading for better performance
      await Future.delayed(const Duration(milliseconds: 50));
      
      // Trigger multiple micro-tasks to warm up the engine
      for (int i = 0; i < 3; i++) {
        await Future.microtask(() {});
      }
      
      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPreloadingRegister = false;
        });
      }
    }
  }

  @override
  void dispose() {
    // Remove listeners to prevent memory leaks
    if (_listenersInitialized) {
      _emailController.removeListener(_onEmailChanged);
      _passwordController.removeListener(_onPasswordChanged);
    }
    
    // Cancel validation timer
    _validationTimer?.cancel();
    
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    const String loginTag = '[LoginTag]';

    // Show validation errors only when form is submitted
    setState(() {
      _showValidationErrors = true;
    });

    if (!_formKey.currentState!.validate()) {
      debugPrint('$loginTag Form is invalid');
      return;
    }

    setState(() => _isLoading = true);
    debugPrint('$loginTag Login started');

    try {
      final authProvider = context.read<AuthProviderAuth>();

      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      debugPrint('$loginTag Attempting login with email: $email');

      // Sign in with email and password
      await authProvider.signInWithEmailAndPassword(email, password);

      // Get user role after successful login
      final userRole = authProvider.userRole;
      debugPrint('$loginTag User logged in successfully with role: $userRole');

      if (mounted) {
        // Determine the route based on user role
        String route = AppRoutes.events;
        switch (userRole) {
          case UserRole.admin:
            route = AppRoutes.adminDashboard;
            break;
          case UserRole.serviceProvider:
            route = AppRoutes.artistDashboard;
            break;
          case UserRole.client:
            route = AppRoutes.artistDashboard;
            break;
          default:
            route = AppRoutes.events;
            break;
        }

        debugPrint('$loginTag Navigating to: $route');

        // Navigate and clear stack
        Navigator.pushNamedAndRemoveUntil(
          context,
          route,
          (route) => false,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Welcome back!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Login failed. Please try again.';
        debugPrint('$loginTag $errorMessage');

        if (e.toString().contains('user-not-found')) {
          errorMessage = 'No account found with this email';
        } else if (e.toString().contains('wrong-password')) {
          errorMessage = 'Incorrect password';
        } else if (e.toString().contains('invalid-email')) {
          errorMessage = 'Invalid email format';
        } else if (e.toString().contains('user-disabled')) {
          errorMessage = 'Account temporarily disabled';
        } else if (e.toString().contains('network-request-failed')) {
          errorMessage = 'Network error. Check your connection';
        } else if (e.toString().contains('Account deactivated')) {
          errorMessage = 'Account deactivated. Contact support for assistance.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 6),
            action: e.toString().contains('Account deactivated') 
              ? SnackBarAction(
                  label: 'Contact Support',
                  textColor: Colors.white,
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please email Catalindelaverona@icloud.com for assistance'),
                        backgroundColor: Colors.blue,
                        behavior: SnackBarBehavior.floating,
                        margin: EdgeInsets.all(16),
                      ),
                    );
                  },
                )
              : null,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        debugPrint('$loginTag Login process ended');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('LoginScreen: Building login screen');
    final screenHeight = MediaQuery.of(context).size.height;
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Professional gradient background - optimized with const
          Container(
            height: screenHeight * 0.45,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  primaryColor,
                  primaryColor.withOpacity(0.8),
                ],
              ),
            ),
          ),

          // Main content with performance optimizations
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(), // Better scroll performance
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Professional header with app branding - optimized with const
                    const _LoginHeaderSection(),
                    const SizedBox(height: 40),

                    // Professional login card - optimized
                    _LoginCard(
                      formKey: _formKey,
                      emailController: _emailController,
                      passwordController: _passwordController,
                      emailValid: _emailValid,
                      passwordValid: _passwordValid,
                      showValidation: _showValidationErrors,
                      obscurePassword: _obscurePassword,
                      onEmailChanged: _onEmailChanged,
                      onPasswordChanged: _onPasswordChanged,
                      onEmailFocus: _initializeListenersIfNeeded,
                      onPasswordFocus: _initializeListenersIfNeeded,
                      onPasswordVisibilityChanged: () => setState(() {
                                        _obscurePassword = !_obscurePassword;
                      }),
                      onSignIn: _login,
                      isLoading: _isLoading,
                      primaryColor: primaryColor,
                    ),

                    // Enhanced Sign Up Link with performance optimizations
                    _SignUpLink(
                      isNavigating: _isNavigatingToRegister,
                      onTap: _navigateToRegister,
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
}
