import 'package:final_event/models/user_role.dart';
import 'package:final_event/screens/profile/artist/verification_request_Screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/providers/profile_provider.dart';
import 'package:final_event/providers/profile_stats_provider.dart';
import 'package:final_event/providers/verification_provider.dart';
import 'package:final_event/config/app_routes.dart';
import 'package:final_event/widgets/profile/profile_tab_view.dart';
import 'package:final_event/widgets/profile/profile_stats.dart';
import 'package:final_event/widgets/premium_feature_widget.dart';

import '../../../providers/auth_provider.dart';
import 'artist_calander_screen.dart';

class UpdatedArtistProfileScreen extends StatefulWidget {
  const UpdatedArtistProfileScreen({super.key});

  @override
  State<UpdatedArtistProfileScreen> createState() => _UpdatedArtistProfileScreenState();
}

class _UpdatedArtistProfileScreenState extends State<UpdatedArtistProfileScreen>
    with SingleTickerProviderStateMixin {

  late TabController _tabController;
  bool _isLoading = true;
  late final UserRole userRole;


  @override
  void initState() {
    super.initState();
    userRole = Provider.of<AuthProviderAuth>(context, listen: false).userRole!;
    final tabCount = userRole == UserRole.serviceProvider ? 5 : 4;
    _tabController = TabController(length: tabCount, vsync: this);
    
    // Use post frame callback to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProfile();
    });
  }

  void _initializeProfile() {
    final profileProvider = context.read<ProfileProvider>();
    final userId = context.read<AuthProviderAuth>().user?.uid;
    
    if (userId != null && profileProvider.currentUserProfile != null) {
      // Profile already loaded, no need to show loading
      setState(() => _isLoading = false);
    } else if (userId != null) {
      // Start loading data immediately but don't block UI
      _loadProfileInBackground(userId);
    } else {
      // No user ID, show error state
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Loads profile data in the background without blocking UI
  Future<void> _loadProfileInBackground(String userId) async {
    try {
      // Load profile data with timeout
      await Future.wait([
        context.read<ProfileProvider>().loadCurrentUserProfile(userId),
        context.read<ProfileStatsProvider>().loadUserStats(userId),
        context.read<VerificationProvider>().checkVerificationStatus(userId),
      ]).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Profile loading timed out');
        },
      );

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToEditProfile() {
    Navigator.pushNamed(context, '/edit-profile').then((_) {
      // Reload profile data after editing
      final userId = context.read<AuthProviderAuth>().user?.uid;
      if (userId != null) {
        _loadProfileInBackground(userId);
      }
    });
  }

  void _navigateToCalendar() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const FixedArtistCalendarScreen(),
      ),
    );
  }

  void _navigateToVerification() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const VerificationRequestScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final profile = profileProvider.currentUserProfile;

    // Show loading screen only if we don't have any profile data
    if (_isLoading && profile == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
          backgroundColor: Theme.of(context).primaryColor,
        ),
        body: _buildLoadingScreen(),
      );
    }

    // Show no profile found screen
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
          backgroundColor: Theme.of(context).primaryColor,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_circle, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'No Profile Found',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create your profile to get started',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _navigateToEditProfile,
                child: const Text('Create Profile'),
              ),
            ],
          ),
        ),
      );
    }

    // Show profile with data
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: _buildHeaderBackground(profile),
              ),
              actions: [
              if(  Provider.of<AuthProviderAuth>(context, listen: false).userRole==UserRole.serviceProvider)
                IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _navigateToCalendar,
                  tooltip: 'My Calendar',
                ),

                if(  Provider.of<AuthProviderAuth>(context, listen: false).userRole==UserRole.serviceProvider)
                Consumer<VerificationProvider>(
                  builder: (context, verificationProvider, child) {
                    if (!verificationProvider.isVerified) {
                      return IconButton(
                        icon: const Icon(Icons.verified_user),
                        onPressed: _navigateToVerification,
                        tooltip: 'Get Verified',
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: _navigateToEditProfile,
                ),
              ],
            ),
          ];
        },
        body: Column(
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: _buildProfileInfo(profile),
              ),
            ),
            Transform.translate(
              offset: const Offset(-16, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 3,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TabBar(
                  controller: _tabController,
                  labelColor: Theme.of(context).primaryColor,
                  unselectedLabelColor: Colors.grey[600],
                  isScrollable: true,
                  indicatorColor: Theme.of(context).primaryColor,
                  indicatorWeight: 3,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w600, 
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500, 
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  tabs: [
                    _buildTabWithIcon('About', Icons.info_outline, Icons.info),
                    _buildTabWithIcon('Gallery', Icons.photo_library_outlined, Icons.photo_library),
                    _buildTabWithIcon('Experience', Icons.work_outline, Icons.work),
                    _buildTabWithIcon('Contact', Icons.contact_phone_outlined, Icons.contact_phone),
                    if (Provider.of<AuthProviderAuth>(context, listen: false).userRole == UserRole.serviceProvider)
                      _buildTabWithIcon('Calendar', Icons.calendar_today_outlined, Icons.calendar_today),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  ProfileTabView(
                    profile: profile,
                    tabType: ProfileTabType.about,
                  ),
                  ProfileTabView(
                    profile: profile,
                    tabType: ProfileTabType.gallery,
                  ),
                  ProfileTabView(
                    profile: profile,
                    tabType: ProfileTabType.experience,
                  ),
                  ProfileTabView(
                    profile: profile,
                    tabType: ProfileTabType.contact,
                  ),

                  if(Provider.of<AuthProviderAuth>(context, listen: false).userRole==UserRole.serviceProvider)
                    _buildCalendarTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Profile header skeleton
          Container(
            height: 200,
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
                Positioned(
                  bottom: 20,
                  left: 20,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.3),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Profile info skeleton
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 24,
                width: 200,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 16,
                width: 150,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: List.generate(3, (index) => Container(
                  margin: const EdgeInsets.only(right: 8),
                  height: 32,
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(16),
                  ),
                )),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Tab content skeleton
          Flexible(
            child: Column(
              children: List.generate(3, (index) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                ),
              )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarPremiumPrompt() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Enhanced icon with gradient background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).primaryColor.withOpacity(0.15),
                  Theme.of(context).primaryColor.withOpacity(0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).primaryColor.withOpacity(0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Icon(
              Icons.calendar_today,
              size: 56,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          
          // Title with enhanced styling
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Calendar Access',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
                fontSize: 22,
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Description
          Text(
            'This feature requires a premium subscription to view calendar availability and manage your schedule.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
              fontSize: 16,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          
          // Benefits container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).primaryColor.withOpacity(0.06),
                  Theme.of(context).primaryColor.withOpacity(0.03),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Premium Calendar Features:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(height: 12),
                _buildBenefitItem('View and manage your availability'),
                _buildBenefitItem('Schedule appointments and events'),
                _buildBenefitItem('Sync with external calendars'),
                _buildBenefitItem('Advanced booking management'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Action button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                // Navigate to subscription screen
                Navigator.pushNamed(context, '/subscription');
              },
              icon: const Icon(Icons.star, size: 20),
              label: const Text(
                'Upgrade to Premium',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                shadowColor: Theme.of(context).primaryColor.withOpacity(0.3),
              ),
            ),
          ),
          
          // Additional info
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.blue.withOpacity(0.1),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue[600],
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Unlock calendar access and many more premium features',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.blue[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle,
              color: Colors.green[600],
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBackground(ArtistProfile profile) {
    return Container(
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
          // Profile picture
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
                        ? Image.network(
                      profile.summary!.pictureUrl!,
                      fit: BoxFit.cover,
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
          
          // Name and skills section - responsive layout
          Positioned(
            bottom: 20,
            left: 140, // Position to the right of profile picture
            right: 20,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Name with verification badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${profile.firstName} ${profile.lastName}',
                            style: const TextStyle(
                              fontSize: 20, // Reduced font size
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Consumer<VerificationProvider>(
                          builder: (context, verificationProvider, child) {
                            if (verificationProvider.isVerified) {
                              return const Icon(
                                Icons.verified,
                                color: Colors.white,
                                size: 18, // Reduced icon size
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 4),
                    
                    // Professional title
                    Text(
                      profile.summary?.title ?? 'Artist',
                      style: TextStyle(
                        fontSize: 14, // Reduced font size
                        color: Colors.white.withOpacity(0.9),
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Skills chips - with overflow handling
                    if (profile.skills.isNotEmpty)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: 40, // Limit height to prevent overflow
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: profile.skills.take(3).map((skill) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  skill,
                                  style: const TextStyle(
                                    fontSize: 11, // Reduced font size
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileInfo(ArtistProfile profile) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // About section with icon - above tabs
          if (profile.summary?.description != null && 
              profile.summary!.description!.isNotEmpty)
            _buildAboutSection(profile),
          
          const SizedBox(height: 16), // Reduced spacing
          
          // Statistics section - above tabs
          _buildStatisticsSection(),
          
          const SizedBox(height: 16), // Reduced spacing
          
          // Action button - above tabs
          _buildActionButton(),
        ],
      ),
    );
  }

  Widget _buildAboutSection(ArtistProfile profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // About header with icon
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.info,
                color: Theme.of(context).primaryColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'About',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          profile.summary!.description!,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[700],
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildStatisticsSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatItem('0', 'Events', Icons.calendar_today),
        _buildStatItem('1', 'Followers', Icons.people),
        _buildStatItem('0', 'Following', Icons.person_add),
      ],
    );
  }

  Widget _buildStatItem(String count, String label, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          color: Theme.of(context).primaryColor,
          size: 24,
        ),
        const SizedBox(height: 4),
        Text(
          count,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton() {
    // Get current user ID
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    
    // Get profile user ID from the profile provider
    final profileProvider = context.read<ProfileProvider>();
    final profileUserId = profileProvider.currentUserProfile?.userId;
    
    // Don't show action button if user is viewing their own profile
    if (currentUserId == profileUserId) {
      return const SizedBox.shrink();
    }
    
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          // Handle unfollow action
        },
        icon: const Icon(Icons.person_remove),
        label: const Text(
          'Unfollow',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey[300],
          foregroundColor: Colors.black87,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicStats() {
    return Consumer<ProfileStatsProvider>(
      builder: (context, statsProvider, child) {
        final userId = context.read<AuthProviderAuth>().user?.uid;
        if (userId == null) return const SizedBox.shrink();

        final stats = statsProvider.getUserStats(userId);

        if (statsProvider.isLoading) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                CircularProgressIndicator(),
              ],
            ),
          );
        }

        if (stats == null) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              ProfileStats(
                count: stats.formattedFollowersCount,
                label: 'Followers',
                onTap: () {
                  // Navigate to followers screen
                },
              ),
              ProfileStats(
                count: stats.formattedFollowingCount,
                label: 'Following',
                onTap: () {
                  // Navigate to following screen
                },
              ),
              ProfileStats(
                count: stats.formattedEventsCount,
                label: 'Events',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.events);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCalendarTab() {
    // Get current user ID
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    
    // Get profile user ID from the profile provider
    final profileProvider = context.read<ProfileProvider>();
    final profileUserId = profileProvider.currentUserProfile?.userId;
    
    // If user is viewing their own profile, show calendar directly
    if (currentUserId == profileUserId) {
      return const FixedArtistCalendarScreen();
    }
    
    // For other users' profiles, show subscription prompt
    return PremiumFeatureWidget(
      feature: 'calendar',
      fallbackWidget: _buildCalendarPremiumPrompt(),
      child: const FixedArtistCalendarScreen(),
    );
  }

  Widget _buildTabWithIcon(String text, IconData icon, IconData activeIcon) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 6),
          Text(text),
        ],
      ),
    );
  }
}
