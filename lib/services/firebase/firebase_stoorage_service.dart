import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:math';
import 'firebase_core_service.dart';
import 'firebase_exception_handler.dart';

/// A service that handles Firebase Storage operations
class FirebaseStorageService {
  final FirebaseCoreService _coreService;

  /// Creates a new FirebaseStorageService instance
  FirebaseStorageService({FirebaseCoreService? coreService})
      : _coreService = coreService ?? FirebaseCoreService();

  /// Returns the FirebaseStorage instance
  FirebaseStorage get _storage => _coreService.storage;

  /// Uploads a file to Firebase Storage
  ///
  /// [path] is the path in Firebase Storage where the file will be stored
  /// [file] is the file to upload
  /// [metadata] is optional metadata to attach to the file
  /// Returns the download URL of the uploaded file
  Future<String> uploadFile(String path, File file, {Map<String, String>? metadata}) async {
    try {
      // Validate file exists and is readable
      if (!await file.exists()) {
        throw Exception('File does not exist');
      }

      // Read file bytes to validate format
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('File is empty');
      }

      // Create storage reference
      final fileRef = _storage.ref().child(path);

      // Set proper metadata
      final settableMetadata = SettableMetadata(
        contentType: _getContentType(file.path, bytes),
        customMetadata: {
          'uploadedAt': DateTime.now().toIso8601String(),
          'originalName': file.path.split('/').last,
          ...?metadata,
        },
        cacheControl: 'public, max-age=86400', // 24 hours cache
      );

      // Upload file with metadata
      final uploadTask = fileRef.putFile(file, settableMetadata);

      // Monitor upload progress
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        debugPrint('Upload progress: ${(progress * 100).toStringAsFixed(2)}%');

        if (snapshot.state == TaskState.error) {
          debugPrint('Upload error state detected');
        }
      });

      // Wait for upload to complete
      final snapshot = await uploadTask;

      if (snapshot.state == TaskState.success) {
        debugPrint('File upload completed successfully');

        // Get download URL with retry logic
        String? downloadUrl;
        int retryCount = 0;
        while (downloadUrl == null && retryCount < 3) {
          try {
            downloadUrl = await fileRef.getDownloadURL();
            debugPrint('File URL generated: $downloadUrl');
          } catch (e) {
            retryCount++;
            if (retryCount >= 3) rethrow;
            await Future.delayed(Duration(seconds: pow(2, retryCount).toInt()));
          }
        }

        if (downloadUrl == null) {
          throw Exception('Failed to generate download URL after retries');
        }

        // Validate the URL is accessible
        try {
          final response = await http.head(Uri.parse(downloadUrl));
          if (response.statusCode != 200) {
            debugPrint('Warning: Generated URL returned status code: ${response.statusCode}');
          }
        } catch (e) {
          debugPrint('Warning: URL validation error: $e');
          // Don't throw here, just log the error as the URL might still work
        }

        return downloadUrl;
      } else {
        throw Exception('Upload failed: ${snapshot.state}');
      }
    } catch (e, stackTrace) {
      debugPrint('File upload error:');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      throw FirebaseException(
        plugin: 'firebase_storage',
        message: 'Failed to upload file: $e',
      );
    }
  }

  /// Uploads an image to Firebase Storage
  ///
  /// [path] is the path in Firebase Storage where the image will be stored
  /// [file] is the image file to upload
  /// [metadata] is optional metadata to attach to the image
  /// Returns the download URL of the uploaded image
  Future<String> uploadImage(String path, File file, {Map<String, String>? metadata}) async {
    try {
      // Validate image format
      final bytes = await file.readAsBytes();
      bool isJpg = bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
      bool isPng = bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47;

      if (!isJpg && !isPng) {
        throw Exception('Invalid image format. Only JPG and PNG are supported.');
      }

      // Add image-specific metadata
      final imageMetadata = {
        'fileType': isJpg ? 'jpg' : 'png',
        ...?metadata,
      };

      return await uploadFile(path, file, metadata: imageMetadata);
    } catch (e) {
      debugPrint('Image upload error: $e');
      rethrow;
    }
  }

  /// Uploads a video to Firebase Storage
  ///
  /// [path] is the path in Firebase Storage where the video will be stored
  /// [file] is the video file to upload
  /// [metadata] is optional metadata to attach to the video
  /// Returns the download URL of the uploaded video
  Future<String> uploadVideo(String path, File file, {Map<String, String>? metadata}) async {
    try {
      // Add video-specific metadata
      final videoMetadata = {
        'fileType': 'video',
        ...?metadata,
      };

      return await uploadFile(path, file, metadata: videoMetadata);
    } catch (e) {
      debugPrint('Video upload error: $e');
      rethrow;
    }
  }

  /// Deletes a file from Firebase Storage
  ///
  /// [path] is the path in Firebase Storage of the file to delete
  Future<void> deleteFile(String path) async {
    try {
      final fileRef = _storage.ref().child(path);
      await fileRef.delete();
      debugPrint('File deleted successfully: $path');
    } catch (e) {
      debugPrint('Error deleting file: $e');
      rethrow;
    }
  }

  /// Gets the content type of a file based on its extension and bytes
  String _getContentType(String filePath, List<int> bytes) {
    final extension = filePath.split('.').last.toLowerCase();

    // Check for image formats
    if (extension == 'jpg' || extension == 'jpeg' ||
        (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8)) {
      return 'image/jpeg';
    } else if (extension == 'png' ||
        (bytes.length >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50 &&
            bytes[2] == 0x4E && bytes[3] == 0x47)) {
      return 'image/png';
    } else if (extension == 'gif') {
      return 'image/gif';
    } else if (extension == 'webp') {
      return 'image/webp';
    }

    // Check for video formats
    if (extension == 'mp4') {
      return 'video/mp4';
    } else if (extension == 'mov') {
      return 'video/quicktime';
    } else if (extension == 'avi') {
      return 'video/x-msvideo';
    } else if (extension == 'webm') {
      return 'video/webm';
    }

    // Check for document formats
    if (extension == 'pdf') {
      return 'application/pdf';
    } else if (extension == 'doc' || extension == 'docx') {
      return 'application/msword';
    } else if (extension == 'xls' || extension == 'xlsx') {
      return 'application/vnd.ms-excel';
    } else if (extension == 'ppt' || extension == 'pptx') {
      return 'application/vnd.ms-powerpoint';
    }

    // Default to octet-stream for unknown types
    return 'application/octet-stream';
  }
}
