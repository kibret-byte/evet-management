import 'package:flutter/material.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/widgets/common/cached_profile_image.dart';

class ProfileHeader extends StatelessWidget {
  final ArtistProfile profile;
  
  const ProfileHeader({
    super.key,
    required this.profile,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.7),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Profile image
          Positioned(
            bottom: 20,
            left: 20,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.grey[300],
                child: ClipOval(
                  child: SizedBox(
                    width: 100,
                    height: 100,
                    child: profile.summary?.pictureUrl != null
                        ? CachedProfileImage(
                            imageUrl: profile.summary!.pictureUrl!,
                            width: 100,
                            height: 100,
                          )
                        : const Icon(
                            Icons.person,
                            size: 64,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ),
          ),
          
          // Artist name and title
          Positioned(
            bottom: 30,
            left: 130,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${profile.firstName} ${profile.lastName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile.summary?.title ?? 'Artist',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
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
