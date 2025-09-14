import 'package:flutter/material.dart';


import '../../models/user_role.dart';



class AccessDeniedScreen extends StatelessWidget {
  final String attemptedRoute;
  final UserRole userRole;

  const AccessDeniedScreen({
    super.key,
    required this.attemptedRoute,
    required this.userRole,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Denied'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.block,
                size: 80,
                color: Colors.red,
              ),
              const SizedBox(height: 24),
              const Text(
                'Access Denied',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'You don\'t have permission to access this page.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              // Text(
              //   'Your role: ${userRole.}',
              //   style: TextStyle(
              //     fontSize: 14,
              //     color: Colors.grey[500],
              //     fontWeight: FontWeight.w500,
              //   ),
              // ),
              const SizedBox(height: 32),
              // ElevatedButton.icon(
              //   onPressed: () {
              //     final dashboardRoute = AppRouter.getDashboardRoute(userRole);
              //     Navigator.pushNamedAndRemoveUntil(
              //       context,
              //       dashboardRoute,
              //           (route) => false,
              //     );
              //   },
              //   icon: const Icon(Icons.home),
              //   label: const Text('Go to Dashboard'),
              //   style: ElevatedButton.styleFrom(
              //     backgroundColor: Colors.blue,
              //     foregroundColor: Colors.white,
              //     padding: const EdgeInsets.symmetric(
              //       horizontal: 24,
              //       vertical: 12,
              //     ),
              //   ),
              // ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
