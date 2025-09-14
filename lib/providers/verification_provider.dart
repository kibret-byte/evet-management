import 'package:flutter/material.dart';
import 'dart:io';
import '../models/verification_request.dart';
import '../services/verification_service.dart';

class VerificationProvider extends ChangeNotifier {
  final VerificationService _verificationService = VerificationService();

  VerificationRequest? _userRequest;
  bool _isVerified = false;
  bool _isLoading = false;
  String? _error;

  // Getters
  VerificationRequest? get userRequest => _userRequest;
  bool get isVerified => _isVerified;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Check user verification status
  Future<void> checkVerificationStatus(String userId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _isVerified = await _verificationService.isUserVerified(userId);
      _userRequest = await _verificationService.getUserVerificationRequest(userId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // Submit verification request with file upload
  Future<bool> submitVerificationRequest({
    required String userId,
    required String userName,
    required String userEmail,
    required List<File> documents,
    String? notes,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _verificationService.submitVerificationRequest(
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        documents: documents,
        notes: notes,
      );

      // Refresh user request
      await checkVerificationStatus(userId);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Submit verification request with URLs (for backward compatibility)
  Future<bool> submitVerificationRequestWithUrls({
    required String userId,
    required String userName,
    required String userEmail,
    required List<String> documentUrls,
    String? notes,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _verificationService.submitVerificationRequestWithUrls(
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        documentUrls: documentUrls,
        notes: notes,
      );

      // Refresh user request
      await checkVerificationStatus(userId);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
