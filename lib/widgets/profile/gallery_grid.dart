import 'package:flutter/material.dart';
import 'package:final_event/models/gallary.dart';
import 'package:final_event/widgets/common/cached_profile_image.dart';
import 'package:final_event/screens/media/media_viewer_screen.dart';

class GalleryGrid extends StatelessWidget {
  final Gallary gallery;
  final bool canViewFullResolution;

  const GalleryGrid({
    super.key,
    required this.gallery,
    this.canViewFullResolution = false,
  });

  @override
  Widget build(BuildContext context) {
    final pictureUrls = gallery.pictureUrls ?? [];
    final videoUrls = gallery.videoUrls ?? [];

    if (pictureUrls.isEmpty && videoUrls.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gallery',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No gallery items available',
            style: TextStyle(
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Gallery',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (pictureUrls.length > 4 || videoUrls.isNotEmpty)
              TextButton(
                onPressed: () {
                  // Navigate to full gallery view
                },
                child: const Text('View All'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemCount: pictureUrls.length + videoUrls.length > 4
              ? 4
              : pictureUrls.length + videoUrls.length,
          itemBuilder: (context, index) {
            if (index < pictureUrls.length) {
              // Photo item
              return _buildPhotoItem(
                context,
                pictureUrls[index],
                index,
                pictureUrls,
              );
            } else {
              // Video item
              final videoIndex = index - pictureUrls.length;
              if (videoIndex < videoUrls.length) {
                return _buildVideoItem(
                  context,
                  videoUrls[videoIndex],
                  videoIndex,
                  videoUrls,
                );
              }
            }
            return const SizedBox.shrink();
          },
        ),
      ],
    );
  }

  Widget _buildPhotoItem(
    BuildContext context,
    String imageUrl,
    int index,
    List<String> allImages,
  ) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MediaViewerScreen(
              mediaUrls: allImages,
              initialIndex: index,
              mediaType: MediaType.image,
            ),
          ),
        );
      },
      child: Stack(
        children: [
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
              child: CachedProfileImage(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoItem(
    BuildContext context,
    String videoUrl,
    int index,
    List<String> allVideos,
  ) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MediaViewerScreen(
              mediaUrls: allVideos,
              initialIndex: index,
              mediaType: MediaType.video,
            ),
          ),
        );
      },
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    color: Colors.black,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
                const Icon(
                  Icons.play_circle_fill,
                  color: Colors.white,
                  size: 48,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
