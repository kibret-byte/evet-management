import 'package:flutter/material.dart';
import 'package:final_event/widgets/common/cached_profile_image.dart';
import 'package:video_player/video_player.dart';

enum MediaType {
  image,
  video,
}

class MediaViewerScreen extends StatefulWidget {
  final List<String> mediaUrls;
  final int initialIndex;
  final MediaType mediaType;

  const MediaViewerScreen({
    super.key,
    required this.mediaUrls,
    required this.initialIndex,
    required this.mediaType,
  });

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late PageController _pageController;
  late int _currentIndex;
  VideoPlayerController? _videoController;
  bool _isVideoPlaying = false;
  bool _isVideoInitialized = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);

    if (widget.mediaType == MediaType.video) {
      _initializeVideoController(widget.mediaUrls[_currentIndex]);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _initializeVideoController(String videoUrl) async {
    if (_videoController != null) {
      await _videoController!.dispose();
    }

    setState(() {
      _isVideoInitialized = false;
      _isVideoPlaying = false;
    });

    try {
      final controller = VideoPlayerController.network(videoUrl);
      await controller.initialize();

      if (mounted) {
        setState(() {
          _videoController = controller;
          _isVideoInitialized = true;
        });
      }
    } catch (e) {
      print('Error initializing video: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading video: $e')),
        );
      }
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });

    if (widget.mediaType == MediaType.video) {
      _initializeVideoController(widget.mediaUrls[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.mediaType == MediaType.image ? 'Photo Gallery' : 'Video Gallery',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          // Media content
          PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: widget.mediaUrls.length,
            itemBuilder: (context, index) {
              final url = widget.mediaUrls[index];

              if (widget.mediaType == MediaType.image) {
                return Center(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 3.0,
                    child: CachedProfileImage(
                      imageUrl: url,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                );
              } else {
                // Video content
                if (index == _currentIndex && _isVideoInitialized && _videoController != null) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_videoController!.value.isPlaying) {
                          _videoController!.pause();
                          _isVideoPlaying = false;
                        } else {
                          _videoController!.play();
                          _isVideoPlaying = true;
                        }
                      });
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AspectRatio(
                          aspectRatio: _videoController!.value.aspectRatio,
                          child: VideoPlayer(_videoController!),
                        ),
                        if (!_isVideoPlaying)
                          Container(
                            color: Colors.black.withOpacity(0.3),
                            child: const Icon(
                              Icons.play_circle_fill,
                              color: Colors.white,
                              size: 64,
                            ),
                          ),
                      ],
                    ),
                  );
                } else {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  );
                }
              }
            },
          ),

          // Navigation controls
          if (widget.mediaUrls.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.mediaUrls.length,
                      (index) => Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index == _currentIndex
                          ? Colors.white
                          : Colors.white.withOpacity(0.5),
                    ),
                  ),
                ),
              ),
            ),

          // Video progress indicator
          if (widget.mediaType == MediaType.video &&
              _isVideoInitialized &&
              _videoController != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: VideoProgressIndicator(
                _videoController!,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: Colors.white,
                  bufferedColor: Colors.white54,
                  backgroundColor: Colors.black45,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
