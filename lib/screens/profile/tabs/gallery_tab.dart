import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/models/gallary.dart';
import 'package:final_event/widgets/common/cached_profile_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';

import '../../../providers/auth_provider.dart';
import '../../../utils/app_disposal_manager.dart';

class GalleryTab extends StatefulWidget {
  final ArtistProfile? profile;
  final Function(bool) onValidationChanged;
  final Function(Map<String, dynamic>) onDataChanged;

  const GalleryTab({
    super.key,
    this.profile,
    required this.onValidationChanged,
    required this.onDataChanged,
  });

  @override
  State<GalleryTab> createState() => _GalleryTabState();
}

class _GalleryTabState extends State<GalleryTab> with AppDisposableMixin {
  // Media lists
  List<MediaItem> _photoItems = [];
  List<MediaItem> _videoItems = [];

  // Picker
  final _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initializeGallery();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _validateForm();
      _updateData();
    });
  }

  void _initializeGallery() {
    if (widget.profile != null) {
      // Convert existing URLs to MediaItems
      final pictureUrls = widget.profile!.gallary.pictureUrls ?? [];
      final videoUrls = widget.profile!.gallary.videoUrls ?? [];

      _photoItems = pictureUrls
          .where((url) => url.isNotEmpty && (url.startsWith('http://') || url.startsWith('https://')))
          .map((url) => MediaItem(
        id: const Uuid().v4(),
        url: url,
        status: MediaStatus.uploaded,
      ))
          .toList();

      _videoItems = videoUrls
          .where((url) => url.isNotEmpty && (url.startsWith('http://') || url.startsWith('https://')))
          .map((url) => MediaItem(
        id: const Uuid().v4(),
        url: url,
        status: MediaStatus.uploaded,
      ))
          .toList();
    }
  }

  void _validateForm() {
    // Gallery is optional
    widget.onValidationChanged(true);
  }

  void _updateData() {
    final pictureUrls = _photoItems
        .where((item) => item.status == MediaStatus.uploaded)
        .map((item) => item.url)
        .toList();

    final videoUrls = _videoItems
        .where((item) => item.status == MediaStatus.uploaded)
        .map((item) => item.url)
        .toList();

    widget.onDataChanged({
      'pictureUrls': pictureUrls,
      'videoUrls': videoUrls,
    });
  }

  Future<void> _pickAndUploadImages() async {
    try {
      final pickedFiles = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (pickedFiles.isNotEmpty) {
        final authProvider = context.read<AuthProviderAuth>();
        final userId = authProvider.user?.uid;

        if (userId == null) {
          _showErrorSnackBar('You must be logged in to upload images');
          return;
        }

        // Create MediaItems for each picked file
        final newItems = pickedFiles.map((file) {
          final item = MediaItem(
            id: const Uuid().v4(),
            file: kIsWeb ? null : File(file.path),
            xFile: file,
            status: MediaStatus.uploading,
          );

          // Start upload
          _uploadMediaItem(item, userId, isVideo: false);

          return item;
        }).toList();

        setState(() {
          _photoItems.addAll(newItems);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Error picking images: $e');
    }
  }

  Future<void> _pickAndUploadVideo() async {
    try {
      final pickedFile = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );

      if (pickedFile != null) {
        final authProvider = context.read<AuthProviderAuth>();
        final userId = authProvider.user?.uid;

        if (userId == null) {
          _showErrorSnackBar('You must be logged in to upload videos');
          return;
        }

        // Create MediaItem for the picked video
        final item = MediaItem(
          id: const Uuid().v4(),
          file: kIsWeb ? null : File(pickedFile.path),
          xFile: pickedFile,
          status: MediaStatus.uploading,
        );

        // Start upload
        _uploadMediaItem(item, userId, isVideo: true);

        setState(() {
          _videoItems.add(item);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Error picking video: $e');
    }
  }

  Future<void> _uploadMediaItem(MediaItem item, String userId, {required bool isVideo}) async {
    try {
      final storage = FirebaseStorage.instance;
      final mediaType = isVideo ? 'videos' : 'images';
      final fileExtension = isVideo ? '.mp4' : '.jpg';
      final storagePath = 'artist_profiles/$userId/gallery/$mediaType/${item.id}$fileExtension';
      final storageRef = storage.ref().child(storagePath);

      UploadTask? uploadTask;

      if (kIsWeb) {
        // Web platform
        if (item.xFile == null) {
          throw Exception('No file selected');
        }

        final bytes = await item.xFile!.readAsBytes();

        final metadata = SettableMetadata(
          contentType: isVideo ? 'video/mp4' : 'image/jpeg',
          customMetadata: {
            'uploaded-by': userId,
            'upload-time': DateTime.now().toIso8601String(),
            'original-filename': item.xFile!.name,
          },
        );

        uploadTask = storageRef.putData(bytes, metadata);
      } else {
        // Mobile platform
        if (item.file == null) {
          throw Exception('No file selected');
        }

        final metadata = SettableMetadata(
          contentType: isVideo ? 'video/mp4' : 'image/jpeg',
          customMetadata: {
            'uploaded-by': userId,
            'upload-time': DateTime.now().toIso8601String(),
            'original-filename': item.file!.path.split('/').last,
          },
        );

        uploadTask = storageRef.putFile(item.file!, metadata);
      }

      // Listen to upload progress
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        print('Upload progress for ${item.id}: $progress');

        // Update item with progress
        _updateItemProgress(item.id, progress, isVideo);
      });

      // Wait for upload to complete
      await uploadTask;

      // Get download URL
      final downloadUrl = await storageRef.getDownloadURL();

      // Update item with URL and status
      _updateItemStatus(item.id, downloadUrl, MediaStatus.uploaded, isVideo);

      // Update parent widget data
      _updateData();
    } catch (e) {
      print('Upload error: $e');

      // Update item with error status
      _updateItemStatus(item.id, null, MediaStatus.failed, isVideo);

      if (mounted) {
        _showErrorSnackBar('Upload failed: $e');
      }
    }
  }

  void _updateItemProgress(String id, double progress, bool isVideo) {
    setState(() {
      final items = isVideo ? _videoItems : _photoItems;
      final index = items.indexWhere((item) => item.id == id);

      if (index != -1) {
        items[index].uploadProgress = progress;
      }
    });
  }

  void _updateItemStatus(String id, String? url, MediaStatus status, bool isVideo) {
    setState(() {
      final items = isVideo ? _videoItems : _photoItems;
      final index = items.indexWhere((item) => item.id == id);

      if (index != -1) {
        items[index].status = status;
        if (url != null) {
          items[index].url = url;
        }
      }
    });
  }

  void _retryUpload(MediaItem item, bool isVideo) {
    final authProvider = context.read<AuthProviderAuth>();
    final userId = authProvider.user?.uid;

    if (userId == null) {
      _showErrorSnackBar('You must be logged in to upload media');
      return;
    }

    setState(() {
      item.status = MediaStatus.uploading;
      item.uploadProgress = 0;
    });

    _uploadMediaItem(item, userId, isVideo: isVideo);
  }

  void _removeMediaItem(String id, bool isVideo) {
    setState(() {
      if (isVideo) {
        _videoItems.removeWhere((item) => item.id == id);
      } else {
        _photoItems.removeWhere((item) => item.id == id);
      }
    });

    _updateData();
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add photos and videos to showcase your work',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 16),

        // Add media buttons
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.center,
        //   children: [
        //     Expanded(
        //       child: ElevatedButton.icon(
        //         onPressed: _pickAndUploadImages,
        //         icon: const Icon(Icons.add_photo_alternate),
        //         label: const Text('Add Photos'),
        //       ),
        //     ),
        //     const SizedBox(width: 16),
        //     Expanded(
        //       child: ElevatedButton.icon(
        //         onPressed: _pickAndUploadVideo,
        //         icon: const Icon(Icons.video_call),
        //         label: const Text('Add Video'),
        //       ),
        //     ),
        //   ],
        // ),

        ElevatedButton.icon(
          onPressed: _pickAndUploadImages,
          icon: const Icon(Icons.add_photo_alternate),
          label: const Text('Add Photos'),
        ),
        const SizedBox(height: 24),

        // Photos section
        _buildSectionHeader('Photos', _photoItems.length),
        const SizedBox(height: 8),

        if (_photoItems.isEmpty)
          _buildEmptyMessage('No photos added yet')
        else
          _buildPhotoGrid(),
        const SizedBox(height: 24),

        ElevatedButton.icon(
          onPressed: _pickAndUploadVideo,
          icon: const Icon(Icons.video_call),
          label: const Text('Add Video'),
        ),
        const SizedBox(height: 24),

        // Videos section
        _buildSectionHeader('Videos', _videoItems.length),
        const SizedBox(height: 8),

        if (_videoItems.isEmpty)
          _buildEmptyMessage('No videos added yet')
        else
          _buildVideoList(),
      ],
    );
  }

  Widget _buildSectionHeader(String title, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '$count ${count == 1 ? 'item' : 'items'}',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          message,
          style: TextStyle(
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _photoItems.length,
      itemBuilder: (context, index) {
        final item = _photoItems[index];
        return _buildPhotoItem(item);
      },
    );
  }

  Widget _buildPhotoItem(MediaItem item) {
    return Stack(
      children: [
        // Photo container
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _buildPhotoContent(item),
          ),
        ),

        // Status overlays
        if (item.status == MediaStatus.uploading)
          _buildUploadingOverlay(item)
        else if (item.status == MediaStatus.failed)
          _buildFailedOverlay(item, false)
        else if (item.status == MediaStatus.uploaded)
            _buildActionOverlay(item, false),
      ],
    );
  }

  Widget _buildPhotoContent(MediaItem item) {
    if (item.file != null && !kIsWeb) {
      // Local file preview
      return Image.file(
        item.file!,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        // Apply blur effect if uploading
        color: item.status == MediaStatus.uploading
            ? Colors.black.withOpacity(0.5)
            : null,
        colorBlendMode: item.status == MediaStatus.uploading
            ? BlendMode.darken
            : BlendMode.srcOver,
      );
    } else if (item.url != null && item.url!.isNotEmpty) {
      // Remote URL image
      return CachedProfileImage(
        imageUrl: item.url,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        // Apply blur effect if uploading
        color: item.status == MediaStatus.uploading
            ? Colors.black.withOpacity(0.5)
            : null,
        colorBlendMode: item.status == MediaStatus.uploading
            ? BlendMode.darken
            : BlendMode.srcOver,
      );
    } else {
      // Placeholder
      return Container(
        color: Colors.grey[300],
        child: const Icon(
          Icons.image,
          color: Colors.grey,
          size: 40,
        ),
      );
    }
  }

  Widget _buildUploadingOverlay(MediaItem item) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
              const SizedBox(height: 8),
              Text(
                '${(item.uploadProgress * 100).toInt()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFailedOverlay(MediaItem item, bool isVideo) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.refresh,
                  color: Colors.white,
                  size: 36,
                ),
                onPressed: () => _retryUpload(item, isVideo),
              ),
              const Text(
                'Retry',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionOverlay(MediaItem item, bool isVideo) {
    return Positioned(
      top: 4,
      right: 4,
      child: Row(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(
                Icons.edit,
                color: Colors.white,
                size: 18,
              ),
              onPressed: () {
                // Edit functionality
                // For now, just show a message
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Edit functionality coming soon')),
                );
              },
              constraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              padding: EdgeInsets.zero,
              iconSize: 18,
            ),
          ),
          const SizedBox(width: 4),
          Container(
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(
                Icons.delete,
                color: Colors.white,
                size: 18,
              ),
              onPressed: () => _removeMediaItem(item.id, isVideo),
              constraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              padding: EdgeInsets.zero,
              iconSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _videoItems.length,
      itemBuilder: (context, index) {
        final item = _videoItems[index];
        return _buildVideoItem(item);
      },
    );
  }

  Widget _buildVideoItem(MediaItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Stack(
        children: [
          // Video content
          Container(
            height: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                // Video thumbnail
                Container(
                  width: 120,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      bottomLeft: Radius.circular(4),
                    ),
                    // Apply blur effect if uploading
                    boxShadow: item.status == MediaStatus.uploading
                        ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ]
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.play_circle_fill,
                        color: Colors.white,
                        size: 40,
                      ),
                      if (item.status == MediaStatus.uploading)
                        Container(
                          color: Colors.black.withOpacity(0.5),
                        ),
                    ],
                  ),
                ),

                // Video info
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          // 'Video ${index + 1}',
                          "1",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.status == MediaStatus.uploading
                              ? 'Uploading... ${(item.uploadProgress * 100).toInt()}%'
                              : item.status == MediaStatus.failed
                              ? 'Upload failed'
                              : 'Uploaded successfully',
                          style: TextStyle(
                            color: item.status == MediaStatus.failed
                                ? Colors.red
                                : item.status == MediaStatus.uploaded
                                ? Colors.green
                                : Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Status overlays
          if (item.status == MediaStatus.uploading)
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: 120,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
                child: Center(
                  child: CircularProgressIndicator(
                    value: item.uploadProgress,
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                ),
              ),
            )
          else if (item.status == MediaStatus.failed)
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: 120,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
                child: Center(
                  child: IconButton(
                    icon: const Icon(
                      Icons.refresh,
                      color: Colors.white,
                      size: 36,
                    ),
                    onPressed: () => _retryUpload(item, true),
                  ),
                ),
              ),
            )
          else if (item.status == MediaStatus.uploaded)
              Positioned(
                top: 8,
                right: 8,
                child: Row(
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 18,
                        ),
                        onPressed: () {
                          // Edit functionality
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Edit functionality coming soon')),
                          );
                        },
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.white,
                          size: 18,
                        ),
                        onPressed: () => _removeMediaItem(item.id, true),
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// Helper class to track media items and their status
class MediaItem {
  final String id;
  File? file;
  XFile? xFile;
  String? url;
  MediaStatus status;
  double uploadProgress;

  MediaItem({
    required this.id,
    this.file,
    this.xFile,
    this.url,
    required this.status,
    this.uploadProgress = 0,
  });
}

enum MediaStatus {
  uploading,
  uploaded,
  failed,
}
