import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/config/theme.dart';
import 'package:final_event/services/storage_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/memory_optimizer.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  bool _isNavigating = false;

  Future<void> _checkAuthAndNavigate() async {
    if (_isNavigating) return; // Prevent multiple navigations
    
    debugPrint('SplashScreen: Checking authentication and navigating...');
    PerformanceMonitor().startOperation('auth_check');
    _isNavigating = true;
    
    try {
      // Get current user
      final user = FirebaseAuth.instance.currentUser;

      // Check if it's first time installation
      final prefs = await SharedPreferences.getInstance();
      final isFirstTime = prefs.getBool('is_first_time') ?? true;

      // Debug info
      debugPrint('User authenticated: ${user != null}');
      debugPrint('Is first time: $isFirstTime');

      // Determine which screen to navigate to
      String routeName;

      if (isFirstTime) {
        // First time installation - go to onboarding
        routeName = AppRoutes.onboarding;
        // Update first time flag
        await prefs.setBool('is_first_time', false);
      } else if (user != null) {
        // User is authenticated - check their role and navigate accordingly
        routeName = await _getUserRoleBasedRoute(user.uid);
      } else {
        // Not first time but not authenticated - go to login
        routeName = AppRoutes.login;
      }

      // Navigate to the appropriate screen
      if (mounted) {
        Navigator.pushReplacementNamed(context, routeName);
      }
    } catch (e) {
      debugPrint('Error in navigation logic: $e');
      // Default to login screen in case of error
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.login);
      }
    } finally {
      PerformanceMonitor().endOperation('auth_check');
    }
  }

  Future<String> _getUserRoleBasedRoute(String userId) async {
    PerformanceMonitor().startOperation('role_check');
    
    try {
      // Cache user role for better performance
      final cacheKey = 'user_role_$userId';
      final cachedRole = MemoryOptimizer().getCachedObject(cacheKey);
      
      if (cachedRole != null) {
        PerformanceMonitor().endOperation('role_check');
        return _getRouteFromRole(cachedRole as String);
      }

      // Get user document from Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data();
        final roleString = userData?['role'] as String?;

        debugPrint('User role from Firestore: $roleString');

        // Cache the role for future use
        if (roleString != null) {
          MemoryOptimizer().cacheObject(cacheKey, roleString, timeout: const Duration(hours: 1));
        }

        // Convert string to UserRole and determine route
        if (roleString != null) {
          final route = _getRouteFromRole(roleString);
          PerformanceMonitor().endOperation('role_check');
          return route;
        }
      }

      // Default to home if no role found
      debugPrint('No role found, defaulting to home');
      PerformanceMonitor().endOperation('role_check');
      return AppRoutes.home;
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      PerformanceMonitor().endOperation('role_check');
      // Default to home in case of error
      return AppRoutes.home;
    }
  }

  String _getRouteFromRole(String roleString) {
    switch (roleString.toLowerCase()) {
      case 'admin':
        debugPrint('Navigating to admin dashboard');
        return AppRoutes.adminDashboard;
      case 'organizer':
        debugPrint('Navigating to organizer dashboard');
        return AppRoutes.organizerDashboard;
      case 'artist':
      case 'user':
      default:
        debugPrint('Navigating to artist/user dashboard');
        return AppRoutes.home;
    }
  }

  @override
  void initState() {
    super.initState();
    PerformanceMonitor().startOperation('splash_init');

    // Setup animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _animationController.forward();

    // Check authentication and first-time status after animation
    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _checkAuthAndNavigate();
      }
    });
    
    PerformanceMonitor().endOperation('splash_init');
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo animation
              ScaleTransition(
                scale: _animation,
                child: FadeTransition(
                  opacity: _animation,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Image(
                        image: AssetImage('assets/images/logo.png'),
                        width: 80,
                        height: 80,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // App name animation
              FadeTransition(
                opacity: _animation,
                child: const Text(
                  'Successino',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FadeTransition(
                opacity: _animation,
                child: const Text(
                  'Event Management Platform',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
