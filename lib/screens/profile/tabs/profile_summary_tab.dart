import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/widgets/common/cached_profile_image.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../../providers/auth_provider.dart';

class ProfileSummaryTab extends StatefulWidget {
  final ArtistProfile? profile;
  final Function(bool) onValidationChanged;
  final Function(Map<String, dynamic>) onDataChanged;

  const ProfileSummaryTab({
    super.key,
    this.profile,
    required this.onValidationChanged,
    required this.onDataChanged,
  });

  @override
  State<ProfileSummaryTab> createState() => _ProfileSummaryTabState();
}

class _ProfileSummaryTabState extends State<ProfileSummaryTab> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final _imagePicker = ImagePicker();

  // Image related variables
  File? _imageFile;
  String? _pictureUrl;
  bool _isImageLoading = false;
  bool _imageUploadFailed = false;

  // Video related variables
  File? _videoFile;
  VideoPlayerController? _videoController;
  String? _videoUrl;
  bool _isVideoLoading = false;
  bool _isVideoPlaying = false;
  bool _videoUploadFailed = false;

  final FocusNode _titleFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _initializeControllers();

    // Set focus to the title field after the widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _titleFocusNode.requestFocus();
      _validateForm();

      // Initialize video player if URL is available
      _initializeVideoPlayer();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocusNode.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  void _initializeControllers() {
    if (widget.profile != null && widget.profile!.summary != null) {
      _titleController.text = widget.profile!.summary!.title ?? '';
      _descriptionController.text = widget.profile!.summary!.description ?? '';
      _pictureUrl = widget.profile!.summary!.pictureUrl;
      _videoUrl = widget.profile!.summary!.videoUrl;
    }

    // Add listeners to all controllers
    _titleController.addListener(_onFormChanged);
    _descriptionController.addListener(_onFormChanged);
  }

  Future<void> _initializeVideoPlayer() async {
    // Only initialize if we have a valid URL
    if (_videoUrl != null &&
        _videoUrl!.isNotEmpty &&
        (_videoUrl!.startsWith('http://') || _videoUrl!.startsWith('https://'))) {
      setState(() {
        _isVideoLoading = true;
      });

      try {
        _videoController = VideoPlayerController.network(_videoUrl!);
        await _videoController!.initialize();
        setState(() {
          _isVideoLoading = false;
        });
      } catch (e) {
        print('Error initializing video player: $e');
        setState(() {
          _isVideoLoading = false;
          _videoUploadFailed = true;
        });
      }
    }
  }

  void _onFormChanged() {
    _validateForm();
    _updateData();
  }

  void _validateForm() {
    final isValid = _formKey.currentState?.validate() ?? false;
    widget.onValidationChanged(isValid);
  }

  void _updateData() {
    final data = {
      'title': _titleController.text,
      'description': _descriptionController.text,
      'pictureUrl': _pictureUrl,
      'videoUrl': _videoUrl,
    };
    widget.onDataChanged(data);
  }

  Future<void> _pickImage() async {
    // Don't allow picking a new image while one is being uploaded
    if (_isImageLoading) return;

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Read the file as bytes to check the actual file format
        final bytes = await pickedFile.readAsBytes();

        // Check file signature/magic numbers for JPG
        bool isJpg = bytes.length >= 2 &&
            bytes[0] == 0xFF &&
            bytes[1] == 0xD8; // JPG file signature

        // Check file signature for PNG
        bool isPng = bytes.length >= 8 &&
            bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47;

        if (!isJpg && !isPng) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please select a valid JPG or PNG image'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        // For web platform
        if (kIsWeb) {
          setState(() {
            _imageFile = null; // Can't use File on web
            _isImageLoading = true;
            _imageUploadFailed = false;
          });
          await _uploadPicture(pickedFile);
        } else {
          // For mobile platform
          final file = File(pickedFile.path);

          // Validate file size (max 5MB)
          final fileSize = await file.length();
          if (fileSize > 5 * 1024 * 1024) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Image size should be less than 5MB'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }

          setState(() {
            _imageFile = file;
            _isImageLoading = true;
            _imageUploadFailed = false;
          });

          // Upload the image
          await _uploadPicture();
        }
      }
    } catch (e) {
      print('Debug - Pick Image Error: $e');
      if (mounted) {
        setState(() {
          _isImageLoading = false;
          _imageUploadFailed = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadPicture([XFile? pickedFile]) async {
    try {
      final authProvider = context.read<AuthProviderAuth>();
      if (authProvider.user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to upload images'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isImageLoading = false;
          _imageUploadFailed = true;
        });
        return;
      }

      final storage = FirebaseStorage.instance;
      final user = authProvider.user!;
      final storagePath = 'artist_profiles/${user.uid}/profile_picture.jpg';
      final imageRef = storage.ref().child(storagePath);

      if (kIsWeb) {
        if (pickedFile == null) throw Exception('No image selected');

        // Read the file as bytes
        final bytes = await pickedFile.readAsBytes();

        // Check file signature/magic numbers for JPG
        bool isJpg = bytes.length >= 2 &&
            bytes[0] == 0xFF &&
            bytes[1] == 0xD8;

        // Check file signature for PNG
        bool isPng = bytes.length >= 8 &&
            bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47;

        // Set content type based on actual file format
        String contentType = isJpg ? 'image/jpeg' : (isPng ? 'image/png' : 'application/octet-stream');

        // Set proper metadata for web upload
        final metadata = SettableMetadata(
          contentType: contentType,
          customMetadata: {
            'uploaded-by': user.uid,
            'upload-time': DateTime.now().toIso8601String(),
            'original-filename': pickedFile.name,
            'file-type': isJpg ? 'jpg' : (isPng ? 'png' : 'unknown'),
          },
        );

        // Upload with metadata
        final task = imageRef.putData(bytes, metadata);

        // Monitor upload progress
        task.snapshotEvents.listen((TaskSnapshot snapshot) {
          print('Debug - Upload progress: ${snapshot.bytesTransferred}/${snapshot.totalBytes}');
        });

        await task;
      } else {
        if (_imageFile == null) throw Exception('No image selected');

        // Read file bytes to determine format
        final bytes = await _imageFile!.readAsBytes();

        // Check file signatures
        bool isJpg = bytes.length >= 2 &&
            bytes[0] == 0xFF &&
            bytes[1] == 0xD8;

        bool isPng = bytes.length >= 8 &&
            bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47;

        // Set content type based on actual file format
        String contentType = isJpg ? 'image/jpeg' : (isPng ? 'image/png' : 'application/octet-stream');

        // Set proper metadata for mobile upload
        final metadata = SettableMetadata(
          contentType: contentType,
          customMetadata: {
            'uploaded-by': user.uid,
            'upload-time': DateTime.now().toIso8601String(),
            'original-filename': _imageFile!.path.split('/').last,
            'file-type': isJpg ? 'jpg' : (isPng ? 'png' : 'unknown'),
          },
        );

        // Upload with metadata
        final task = imageRef.putFile(_imageFile!, metadata);

        // Monitor upload progress
        task.snapshotEvents.listen((TaskSnapshot snapshot) {
          print('Debug - Upload progress: ${snapshot.bytesTransferred}/${snapshot.totalBytes}');
        });

        await task;
      }

      // Get download URL
      final downloadUrl = await imageRef.getDownloadURL();
      print('Debug - Download URL: $downloadUrl');

      if (mounted) {
        setState(() {
          _pictureUrl = downloadUrl;
          _isImageLoading = false;
          _imageUploadFailed = false;
        });

        // Update parent widget with new data
        _updateData();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture uploaded successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Debug - Upload Error: $e');
      if (mounted) {
        setState(() {
          _isImageLoading = false;
          _imageUploadFailed = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickVideo() async {
    // Don't allow picking a new video while one is being uploaded
    if (_isVideoLoading) return;

    try {
      final pickedFile = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );

      if (pickedFile != null) {
        // For mobile platforms
        if (!kIsWeb) {
          final videoFile = File(pickedFile.path);

          // Check file size (max 50MB)
          final fileSize = await videoFile.length();
          if (fileSize > 50 * 1024 * 1024) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Video size should be less than 50MB'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }

          // Initialize video controller for preview
          final controller = VideoPlayerController.file(videoFile);
          await controller.initialize();

          // Dispose old controller if exists
          _videoController?.dispose();

          setState(() {
            _videoFile = videoFile;
            _videoController = controller;
            _isVideoLoading = true;
            _videoUploadFailed = false;
          });
        } else {
          // For web platform
          setState(() {
            _videoFile = null; // Can't use File on web
            _isVideoLoading = true;
            _videoUploadFailed = false;
          });
        }

        // Upload the video
        await _uploadVideo(pickedFile);
      }
    } catch (e) {
      print('Debug - Pick Video Error: $e');
      if (mounted) {
        setState(() {
          _isVideoLoading = false;
          _videoUploadFailed = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick video: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _uploadVideo([XFile? pickedFile]) async {
    try {
      final authProvider = context.read<AuthProviderAuth>();
      final user = authProvider.user;

      // Check login and user ID
      if (user == null || user.uid.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You must be logged in to upload videos.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
        setState(() {
          _isVideoLoading = false;
          _videoUploadFailed = true;
        });
        return;
      }

      final storage = FirebaseStorage.instance;
      final videoRef = storage
          .ref()
          .child('artist_profiles/${user.uid}/introduction_video.mp4');

      if (kIsWeb) {
        if (pickedFile == null) throw Exception('No video selected');

        // For web, we need to use putData with the bytes
        final bytes = await pickedFile.readAsBytes();

        // Set metadata for web upload
        final metadata = SettableMetadata(
          contentType: 'video/mp4',
          customMetadata: {
            'uploaded-by': user.uid,
            'upload-time': DateTime.now().toIso8601String(),
            'original-filename': pickedFile.name,
          },
        );

        // Upload with metadata
        final task = videoRef.putData(bytes, metadata);

        // Monitor upload progress
        task.snapshotEvents.listen((TaskSnapshot snapshot) {
          print('Debug - Video upload progress: ${snapshot.bytesTransferred}/${snapshot.totalBytes}');
        });

        await task;
      } else {
        // For mobile platforms
        if (_videoFile == null) throw Exception('No video selected');

        print('Debug: Uploading file at ${_videoFile!.path}');

        // Set metadata for mobile upload
        final metadata = SettableMetadata(
          contentType: 'video/mp4',
          customMetadata: {
            'uploaded-by': user.uid,
            'upload-time': DateTime.now().toIso8601String(),
            'original-filename': _videoFile!.path.split('/').last,
          },
        );

        // Upload with metadata
        final task = videoRef.putFile(_videoFile!, metadata);

        // Monitor upload progress
        task.snapshotEvents.listen((TaskSnapshot snapshot) {
          print('Debug - Video upload progress: ${snapshot.bytesTransferred}/${snapshot.totalBytes}');
        });

        await task;
      }

      // Get download URL
      final downloadUrl = await videoRef.getDownloadURL();
      print('Debug - Video Download URL: $downloadUrl');

      if (!mounted) return;

      // Initialize video player with the new URL
      if (_videoController != null) {
        await _videoController!.dispose();
      }

      final newController = VideoPlayerController.network(downloadUrl);
      await newController.initialize();

      setState(() {
        _videoUrl = downloadUrl;
        _videoController = newController;
        _isVideoLoading = false;
        _videoUploadFailed = false;
      });

      // Update parent widget with new data
      _updateData();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video uploaded successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Upload Error: $e');
      if (!mounted) return;

      setState(() {
        _isVideoLoading = false;
        _videoUploadFailed = true;
      });

      String errorMessage = 'Video upload failed.';
      if (e.toString().contains('unauthorized')) {
        errorMessage = 'Unauthorized. Please log in again.';
      } else if (e.toString().contains('quota')) {
        errorMessage = 'Storage quota exceeded.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      onChanged: _validateForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Picture
          Center(
            child: Column(
              children: [
                GestureDetector(
                  onTap: _isImageLoading ? null : _pickImage,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _imageUploadFailed
                            ? Colors.red
                            : Theme.of(context).primaryColor,
                        width: 2,
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Profile image
                        ClipOval(
                          child: _imageFile != null && !kIsWeb
                              ? Image.file(
                            _imageFile!,
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                            // Apply blur effect if uploading
                            color: _isImageLoading
                                ? Colors.black.withOpacity(0.5)
                                : null,
                            colorBlendMode: _isImageLoading
                                ? BlendMode.darken
                                : BlendMode.srcOver,
                          )
                              : CachedProfileImage(
                            imageUrl: _pictureUrl,
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                            // Apply blur effect if uploading
                            color: _isImageLoading
                                ? Colors.black.withOpacity(0.5)
                                : null,
                            colorBlendMode: _isImageLoading
                                ? BlendMode.darken
                                : BlendMode.srcOver,
                          ),
                        ),

                        // Loading indicator overlay
                        if (_isImageLoading)
                          const Positioned.fill(
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              ),
                            ),
                          ),

                        // Retry icon for failed uploads
                        if (_imageUploadFailed)
                          Positioned.fill(
                            child: Center(
                              child: Icon(
                                Icons.refresh,
                                color: Colors.red,
                                size: 40,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _isImageLoading ? null : _pickImage,
                  child: const Text('Change Profile Picture'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Professional Title
          TextFormField(
            controller: _titleController,
            focusNode: _titleFocusNode,
            decoration: const InputDecoration(
              labelText: 'Professional Title *',
              hintText: 'e.g., Photographer, Musician, Event Planner',
            ),
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) {
              FocusScope.of(context).nextFocus();
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your professional title';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Description
          TextFormField(
            controller: _descriptionController,
            decoration: const InputDecoration(
              labelText: 'About Me *',
              hintText: 'Describe yourself and your work',
              alignLabelWithHint: true,
            ),
            maxLines: 5,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) {
              FocusScope.of(context).nextFocus();
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter a description';
              }
              if (value.length < 50) {
                return 'Description should be at least 50 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Profile Video
          const Text(
            'Profile Video (Optional)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _isVideoLoading ? null : _pickVideo,
            child: Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _videoUploadFailed
                      ? Colors.red
                      : Colors.grey,
                  width: _videoUploadFailed ? 2 : 1,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Video player or placeholder
                  if (_videoController != null && _videoController!.value.isInitialized)
                    AspectRatio(
                      aspectRatio: _videoController!.value.aspectRatio,
                      child: VideoPlayer(_videoController!),
                    )
                  else if (!_isVideoLoading)
                    const Center(
                      child: Icon(
                        Icons.videocam,
                        color: Colors.grey,
                        size: 48,
                      ),
                    ),

                  // Play/pause button for initialized video
                  if (_videoController != null &&
                      _videoController!.value.isInitialized &&
                      !_isVideoLoading)
                    IconButton(
                      icon: Icon(
                        _videoController!.value.isPlaying
                            ? Icons.pause
                            : Icons.play_arrow,
                        size: 48,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _videoController!.value.isPlaying
                              ? _videoController!.pause()
                              : _videoController!.play();
                        });
                      },
                    ),

                  // Loading indicator
                  if (_isVideoLoading)
                    const Center(
                      child: CircularProgressIndicator(),
                    ),

                  // Retry icon for failed uploads
                  if (_videoUploadFailed)
                    const Center(
                      child: Icon(
                        Icons.refresh,
                        color: Colors.red,
                        size: 48,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: ElevatedButton.icon(
              onPressed: _isVideoLoading ? null : _pickVideo,
              icon: const Icon(Icons.upload),
              label: Text(_videoUrl == null || _videoUrl!.isEmpty
                  ? 'Upload Video'
                  : 'Change Video'),
            ),
          ),
        ],
      ),
    );
  }
}
