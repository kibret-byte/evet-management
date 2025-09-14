import 'package:flutter/material.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:video_player/video_player.dart';

class ProfileSummary extends StatefulWidget {
  final ArtistProfile profile;
  
  const ProfileSummary({
    super.key,
    required this.profile,
  });
  
  @override
  State<ProfileSummary> createState() => _ProfileSummaryState();
}

class _ProfileSummaryState extends State<ProfileSummary> {
  VideoPlayerController? _controller;
  bool _isPlaying = false;
  
  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }
  
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
  
  Future<void> _initializeVideo() async {
    if (widget.profile.summary?.videoUrl != null && 
        widget.profile.summary!.videoUrl!.isNotEmpty) {
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.profile.summary!.videoUrl!),
      );
      await _controller!.initialize();
      setState(() {});
    }
  }
  
  void _togglePlayback() {
    if (_controller == null) return;
    
    setState(() {
      if (_isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
      _isPlaying = !_isPlaying;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'About',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.profile.summary?.description ?? 'No description available',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[700],
          ),
        ),
        
        // Profile video with proper constraints
        if (_controller != null && _controller!.value.isInitialized) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: 200, // Fixed height to prevent overflow
            child: GestureDetector(
              onTap: _togglePlayback,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AspectRatio(
                      aspectRatio: _controller!.value.aspectRatio,
                      child: VideoPlayer(_controller!),
                    ),
                  ),
                  if (!_isPlaying)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
