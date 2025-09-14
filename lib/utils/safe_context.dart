import 'package:flutter/material.dart';

/// Utility class to safely handle BuildContext usage across async operations
/// This prevents crashes when BuildContext is used after async operations
class SafeContext {
  /// Safely executes a function if the context is still mounted
  static void safeExecute(BuildContext context, VoidCallback callback) {
    if (context.mounted) {
      callback();
    }
  }

  /// Safely executes an async function if the context is still mounted
  static Future<T?> safeExecuteAsync<T>(
    BuildContext context,
    Future<T> Function() callback,
  ) async {
    if (context.mounted) {
      return await callback();
    }
    return null;
  }

  /// Safely shows a SnackBar if the context is still mounted
  static void safeShowSnackBar(BuildContext context, String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  /// Safely navigates if the context is still mounted
  static void safeNavigate(BuildContext context, Widget page) {
    if (context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => page),
      );
    }
  }

  /// Safely pops the current route if the context is still mounted
  static void safePop(BuildContext context) {
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  /// Safely shows a dialog if the context is still mounted
  static Future<T?> safeShowDialog<T>(
    BuildContext context,
    Widget Function(BuildContext) builder,
  ) async {
    if (context.mounted) {
      return await showDialog<T>(context: context, builder: builder);
    }
    return null;
  }

  /// Get a SafeContext instance for the given context
  static SafeContextInstance of(BuildContext context) {
    return SafeContextInstance(context);
  }
}

/// Instance class for SafeContext operations
class SafeContextInstance {
  final BuildContext _context;

  SafeContextInstance(this._context);

  /// Safely shows a SnackBar
  void showSnackBar(SnackBar snackBar) {
    if (_context.mounted) {
      ScaffoldMessenger.of(_context).showSnackBar(snackBar);
    }
  }

  /// Safely navigates to a named route
  void navigateToNamed(String routeName, {Object? arguments}) {
    if (_context.mounted) {
      Navigator.of(_context).pushNamed(routeName, arguments: arguments);
    }
  }

  /// Safely navigates to a named route and waits for result
  Future<T?> navigateToNamedAsync<T>(String routeName, {Object? arguments}) async {
    if (_context.mounted) {
      return await Navigator.of(_context).pushNamed<T>(routeName, arguments: arguments);
    }
    return null;
  }

  /// Safely navigates to a new page
  void navigateTo(Widget page) {
    if (_context.mounted) {
      Navigator.of(_context).push(
        MaterialPageRoute(builder: (context) => page),
      );
    }
  }

  /// Safely pops the current route
  void pop([Object? result]) {
    if (_context.mounted) {
      Navigator.of(_context).pop(result);
    }
  }

  /// Safely navigates to a named route and clears the stack
  void navigateToNamedAndClear(String routeName) {
    if (_context.mounted) {
      Navigator.of(_context).pushNamedAndRemoveUntil(
        routeName,
        (route) => false,
      );
    }
  }
} 
