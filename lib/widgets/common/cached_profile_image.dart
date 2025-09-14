import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CachedProfileImage extends StatelessWidget {
  final String? imageUrl;
  final double width;
  final double height;
  final BoxFit fit;
  final Color? color;
  final BlendMode? colorBlendMode;

  const CachedProfileImage({
    super.key,
    required this.imageUrl,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
    this.color,
    this.colorBlendMode,
  });

  @override
  Widget build(BuildContext context) {
    // Check if the URL is valid (not null, not empty, and has a proper scheme)
    final isValidUrl = imageUrl != null &&
        imageUrl!.isNotEmpty &&
        (imageUrl!.startsWith('http://') || imageUrl!.startsWith('https://'));

    if (!isValidUrl) {
      // Return a placeholder if URL is invalid
      return Container(
        width: width,
        height: height,
        color: Colors.grey[300],
        child: Icon(
          Icons.image,
          color: Colors.grey[600],
          size: width > 50 ? 40 : 24,
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl!,
      width: width,
      height: height,
      fit: fit,
      color: color,
      colorBlendMode: colorBlendMode,
      placeholder: (context, url) => Container(
        color: Colors.grey[200],
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ),
      ),
      errorWidget: (context, url, error) => Container(
        color: Colors.grey[300],
        child: Icon(
          Icons.broken_image,
          color: Colors.grey[600],
          size: width > 50 ? 40 : 24,
        ),
      ),
    );
  }
}
