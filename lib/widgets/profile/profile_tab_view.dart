import 'package:final_event/models/artist_profile.dart' show ArtistProfile;
import 'package:flutter/material.dart';
import 'package:final_event/widgets/profile/profile_summary.dart';
import 'package:final_event/widgets/profile/profile_details.dart';
import 'package:final_event/widgets/profile/gallery_grid.dart';
import 'package:final_event/widgets/profile/experience_list.dart';
import 'package:final_event/widgets/profile/skills_display.dart';

enum ProfileTabType {
  about,
  gallery,
  experience,
  contact,
}

class ProfileTabView extends StatelessWidget {
  final ArtistProfile profile;
  final ProfileTabType tabType;
  
  const ProfileTabView({
    super.key,
    required this.profile,
    required this.tabType,
  });
  
  @override
  Widget build(BuildContext context) {
    switch (tabType) {
      case ProfileTabType.about:
        return _buildAboutTab(context);
      case ProfileTabType.gallery:
        return _buildGalleryTab(context);
      case ProfileTabType.experience:
        return _buildExperienceTab(context);
      case ProfileTabType.contact:
        return _buildContactTab(context);
    }
  }
  
  Widget _buildAboutTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSummary(profile: profile),
          const SizedBox(height: 24),
          SkillsDisplay(skills: profile.skills),
        ],
      ),
    );
  }
  
  Widget _buildGalleryTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: GalleryGrid(
        gallery: profile.gallary,
        canViewFullResolution: true,
      ),
    );
  }
  
  Widget _buildExperienceTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ExperienceList(experiences: profile.experiences),
    );
  }
  
  Widget _buildContactTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProfileDetails(profile: profile),
    );
  }
}
