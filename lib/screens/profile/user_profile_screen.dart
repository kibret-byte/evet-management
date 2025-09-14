import 'package:final_event/models/user_role.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/providers/profile_provider.dart';
import '../../providers/SimpleSubscriptionProvider.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/widgets/profile/profile_details.dart';
import 'package:final_event/widgets/profile/profile_summary.dart';
import 'package:final_event/widgets/profile/experience_list.dart';
import 'package:final_event/widgets/profile/gallery_grid.dart';
import 'package:final_event/widgets/profile/skills_display.dart';
import 'package:final_event/screens/profile/artist/artist_calander_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:final_event/screens/profile/artist/updated_artist_profile_screen.dart';
import 'package:final_event/widgets/premium_feature_widget.dart';
import 'package:final_event/widgets/profile/profile_tab_view.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/widgets/common/report_content_dialog.dart';
import 'package:final_event/widgets/common/block_user_dialog.dart';
import 'package:final_event/models/content_moderation.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/utils/safe_context.dart';
import 'package:final_event/providers/profile_stats_provider.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;
  final bool isOwnProfile;

  const UserProfileScreen({
    super.key,
    required this.userId,
    this.isOwnProfile = false,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen>
    with TickerProviderStateMixin {
  
  TabController? _tabController;
  bool _isLoading = true;
  bool _isProfileLoaded = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeTabController();
    // Defer profile loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
    _initializeProfileData();
    });
  }

  @override
  void dispose() {
    _tabController?.dispose();
    context.read<ProfileProvider>().clearSelectedProfile();
    super.dispose();
  }

  void _initializeTabController() {
    final userRole = context.read<AuthProviderAuth>().userRole ?? UserRole.client;
    final tabCount = userRole == UserRole.admin ? 5 : 4;
    _tabController?.dispose();
    _tabController = TabController(length: tabCount, vsync: this);
  }

  void _initializeProfileData() {
    final profileProvider = context.read<ProfileProvider>();
    if (profileProvider.selectedProfile != null) {
      _setProfileLoaded();
      _setLoadingState(false);
    } else {
      _loadProfileInBackground();
    }
  }

  Future<void> _loadProfileInBackground() async {
    try {
      // Load profile first, then other data
      await _loadProfile();
      
      // Load other data in parallel after profile is loaded
      if (mounted) {
      await Future.wait([
        _loadSubscription(),
          _loadProfileStats(),
      ]).timeout(
          const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Profile loading timed out');
        },
      );
      }

      if (mounted) {
        _setLoadingState(false);
      }
    } catch (e) {
      if (mounted) {
        _setLoadingState(false);
        _handleLoadError(e);
      }
    }
  }

  Future<void> _loadProfile() async {
    try {
      final profileProvider = context.read<ProfileProvider>();
      await profileProvider.loadSelectedProfile(widget.userId);
      if (mounted) {
      _setProfileLoaded();
      }
    } catch (e) {
      if (mounted) {
      _setProfileLoaded();
      _setErrorMessage('Failed to load profile');
      }
    }
  }

  Future<void> _loadSubscription() async {
    try {
      final currentUserId = context.read<AuthProviderAuth>().user?.uid;
      final userRole = context.read<AuthProviderAuth>().userRole;
      final userRoleStr = userRole?.value ?? 'client';

      if (currentUserId != null && userRole != UserRole.admin) {
        // Only initialize subscription for non-admin users
        final subscriptionProvider = context.read<SimpleSubscriptionProvider>();

        // Initialize if not already done
        if (!subscriptionProvider.hasActiveSubscription && subscriptionProvider.error == null) {
          await subscriptionProvider.initialize(currentUserId, userRoleStr);
        }
      }

    } catch (e) {

    }
  }

  Future<void> _loadProfileStats() async {
    try {
      final statsProvider = context.read<ProfileStatsProvider>();
      final currentUserId = context.read<AuthProviderAuth>().user?.uid;
      
      // Load stats for the profile being viewed
      await statsProvider.loadUserStats(widget.userId);
      
      // Check follow status if not own profile
      if (currentUserId != null && currentUserId != widget.userId) {
        await statsProvider.checkFollowStatus(currentUserId, widget.userId);
      }
    } catch (e) {
      debugPrint('Error loading profile stats: $e');
    }
  }

  void _setLoadingState(bool loading) {
    if (mounted) {
      setState(() {
        _isLoading = loading;
        if (loading) _errorMessage = null;
      });
    }
  }

  void _setProfileLoaded() {
    if (mounted) {
      setState(() => _isProfileLoaded = true);
    }
  }



  void _setErrorMessage(String message) {
    if (mounted) {
      setState(() => _errorMessage = message);
    }
  }

  void _handleLoadError(dynamic error) {
    if (mounted) {
      _setErrorMessage('Failed to load profile data');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading profile: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  @override
  Widget build(BuildContext context) {
    if (_isLoading && !_isProfileLoaded) {
      return const _ProfileLoadingScreen();
    }

    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        return _buildProfileContent(profileProvider);
      },
    );
  }


  Widget _buildProfileContent(ProfileProvider profileProvider) {
    final profile = profileProvider.selectedProfile;
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    final isOwnProfile = currentUserId == widget.userId;
    final userRole = context.read<AuthProviderAuth>().userRole ?? UserRole.client;

    if (profile == null) {
      return _ProfileErrorScreen(
        errorMessage: _errorMessage,
        profileError: profileProvider.error,
        onRetry: _loadProfileInBackground,
      );
    }

    if (_tabController == null) {
      _initializeTabController();
    }
    
    return _ProfileContentScreen(
      profile: profile,
      userRole: userRole,
      isOwnProfile: isOwnProfile,
      tabController: _tabController!,
      userId: widget.userId,
    );
  }
}

class _ProfileLoadingScreen extends StatelessWidget {
  const _ProfileLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Enhanced loading header
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
        elevation: 0,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  colors: [
                      Theme.of(context).primaryColor,
                      Theme.of(context).primaryColor.withOpacity(0.8),
                      Theme.of(context).primaryColor.withOpacity(0.6),
                  ],
                ),
              ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isSmallScreen = constraints.maxWidth < 400;
                    final imageSize = isSmallScreen ? 80.0 : 120.0;
                    
                    return Padding(
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                child: Row(
                  children: [
                          // Loading profile image
                    Container(
                            width: imageSize,
                            height: imageSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.3),
                              border: Border.all(
                                color: Colors.white,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          
                          // Loading profile info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                        children: [
                                // Name skeleton
                          Container(
                                  width: isSmallScreen ? 150 : 200,
                                  height: isSmallScreen ? 24 : 32,
                            decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                                const SizedBox(height: 12),
                                
                                // Title skeleton
                          Container(
                                  width: isSmallScreen ? 100 : 150,
                                  height: isSmallScreen ? 16 : 20,
                            decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                
                                // Skills skeleton
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: List.generate(3, (index) => Container(
                                    width: isSmallScreen ? 60 : 80,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  )),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
                    );
                  },
                ),
              ),
            ),
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.arrow_back, color: Colors.black87),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          
          // Loading profile info section
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Theme.of(context).primaryColor,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'About',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
            ),
            const SizedBox(height: 16),
                  
                  // Bio skeleton
            Column(
                    children: List.generate(3, (index) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      height: 16,
                      width: index == 2 ? 120 : double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )),
                  ),
                ],
              ),
            ),
          ),
          
          // Loading stats section
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(3, (index) => Column(
                  mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                      width: 48,
                      height: 48,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                        shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                      width: 40,
                      height: 20,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                    const SizedBox(height: 4),
                    Container(
                      width: 60,
                      height: 14,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                )),
              ),
            ),
          ),
          
          // Loading tab content
          SliverToBoxAdapter(
              child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: List.generate(4, (index) => Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                ),
                )),
                ),
              ),
            ),
          ],
      ),
    );
  }
}

class _ProfileErrorScreen extends StatelessWidget {
  final String? errorMessage;
  final String? profileError;
  final VoidCallback onRetry;

  const _ProfileErrorScreen({
    this.errorMessage,
    this.profileError,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              errorMessage ?? 'Profile not found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              profileError ?? 'This user has not created a profile yet',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileContentScreen extends StatefulWidget {
  final ArtistProfile profile;
  final UserRole userRole;
  final bool isOwnProfile;
  final TabController tabController;
  final String userId;

  const _ProfileContentScreen({
    required this.profile,
    required this.userRole,
    required this.isOwnProfile,
    required this.tabController,
    required this.userId,
  });

  @override
  State<_ProfileContentScreen> createState() => _ProfileContentScreenState();
}

class _ProfileContentScreenState extends State<_ProfileContentScreen> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Enhanced App Bar with gradient background
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildEnhancedHeaderBackground(),
            ),
            actions: _buildAppBarActions(),
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                child: const Icon(Icons.arrow_back, color: Colors.black87),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          
          // Profile Info Section
          SliverToBoxAdapter(
            child: _buildEnhancedProfileInfo(),
          ),
          
          // Stats Section
          SliverToBoxAdapter(
            child: _buildEnhancedStats(),
          ),
          
          // Tab Bar
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverAppBarDelegate(
              TabBar(
                controller: widget.tabController,
                labelColor: Theme.of(context).primaryColor,
                unselectedLabelColor: Colors.grey[600],
                indicatorColor: Theme.of(context).primaryColor,
                indicatorWeight: 3,
                isScrollable: true,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
                tabs: [
                  Tab(text: 'About'),
                  Tab(text: 'Gallery'),
                  Tab(text: 'Experience'),
                  if (widget.userRole == UserRole.admin)
                    Tab(text: 'Contact'),
                  if (widget.userRole == UserRole.serviceProvider)
                    Tab(text: 'Calendar'),
                ],
              ),
            ),
          ),
          
          // Tab Content
          SliverFillRemaining(
                  child: TabBarView(
              controller: widget.tabController,
                    children: [
                      ProfileTabView(
                  profile: widget.profile,
                        tabType: ProfileTabType.about,
                      ),
                      ProfileTabView(
                  profile: widget.profile,
                        tabType: ProfileTabType.gallery,
                      ),
                      ProfileTabView(
                  profile: widget.profile,
                        tabType: ProfileTabType.experience,
                      ),
                if (widget.userRole == UserRole.admin)
                        ProfileTabView(
                    profile: widget.profile,
                          tabType: ProfileTabType.contact,
                        ),
                if (widget.userRole == UserRole.serviceProvider)
                  PremiumFeatureWidget(
                    feature: 'calendar',
                    fallbackWidget: _buildCalendarPremiumPrompt(),
                    child: const FixedArtistCalendarScreen(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedHeaderBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.8),
            Theme.of(context).primaryColor.withOpacity(0.6),
          ],
        ),
      ),
      child: Stack(
          children: [
          // Background pattern
          Positioned.fill(
            child: Opacity(
              opacity: 0.1,
              child: Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const AssetImage('assets/images/logo.png'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.white.withOpacity(0.1),
                      BlendMode.overlay,
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Profile image and info
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isSmallScreen = constraints.maxWidth < 400;
                final imageSize = isSmallScreen ? 80.0 : 120.0;
                final fontSize = isSmallScreen ? 20.0 : 28.0;
                final titleFontSize = isSmallScreen ? 14.0 : 18.0;
                
                return Row(
                  children: [
                    // Enhanced profile image
                    Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 4,
                        ),
        boxShadow: [
          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CircleAvatar(
                        radius: imageSize / 2,
                        backgroundColor: Colors.grey[300],
        child: ClipOval(
                          child: widget.profile.summary?.pictureUrl != null
                ? CachedNetworkImage(
                                  imageUrl: widget.profile.summary!.pictureUrl!,
              fit: BoxFit.cover,
                                  width: imageSize,
                                  height: imageSize,
              placeholder: (context, url) => Container(
                                    color: Colors.grey[300],
                child: Icon(
                  Icons.person,
                                      size: imageSize / 2,
                                      color: Colors.grey,
                ),
              ),
              errorWidget: (context, url, error) => Icon(
                Icons.person,
                                    size: imageSize / 2,
                                    color: Colors.grey,
              ),
            )
                : Icon(
              Icons.person,
                                  size: imageSize / 2,
                                  color: Colors.grey,
            ),
          ),
        ),
                    ),
                    
                    const SizedBox(width: 20),
                    
                    // Profile name and title
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              '${widget.profile.firstName} ${widget.profile.lastName}',
                              style: TextStyle(
                                fontSize: fontSize,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                shadows: const [
                                  Shadow(
                                    offset: Offset(0, 2),
                                    blurRadius: 4,
                                    color: Colors.black26,
                                  ),
                                ],
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Flexible(
                            child: Text(
                              widget.profile.summary?.title ?? 'Professional',
                              style: TextStyle(
                                fontSize: titleFontSize,
                                color: Colors.white.withOpacity(0.9),
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(height: 12),
                          
                          // Skills chips
                          if (widget.profile.skills.isNotEmpty)
                            Flexible(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: widget.profile.skills.take(3).map((skill) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      skill,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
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

  List<Widget> _buildAppBarActions() {
    final actions = <Widget>[];
    
    // Add action buttons with enhanced styling
    if (!widget.isOwnProfile) {
      actions.addAll([
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.more_vert, color: Colors.black87),
          ),
          onPressed: _showProfileOptions,
        ),
      ]);
    }
    
    return actions;
  }

  Widget _buildEnhancedProfileInfo() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: Theme.of(context).primaryColor,
                size: 24,
              ),
              const SizedBox(width: 12),
          Text(
                'About',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
            ),
          ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            widget.profile.summary?.description ?? 'No bio available',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[700],
              height: 1.6,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedStats() {
    return Consumer<ProfileStatsProvider>(
      builder: (context, statsProvider, child) {
        final stats = statsProvider.getUserStats(widget.userId);
        final currentUserId = context.read<AuthProviderAuth>().user?.uid;
        final isOwnProfile = currentUserId == widget.userId;

        if (statsProvider.isLoading) {
    return Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(3, (index) => Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 40,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 60,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              )),
            ),
          );
        }

          return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
            color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildDynamicStatItem(
                    'Events',
                    stats?.formattedEventsCount ?? '0',
                    Icons.event,
                    () {
                      // Navigate to user's events
                      Navigator.pushNamed(context, '/events');
                    },
                  ),
                  _buildDynamicStatItem(
                    'Followers',
                    stats?.formattedFollowersCount ?? '0',
                    Icons.people,
                    () {
                      // Navigate to followers list
                      _showFollowersList();
                    },
                  ),
                  _buildDynamicStatItem(
                    'Following',
                    stats?.formattedFollowingCount ?? '0',
                    Icons.person_add,
                    () {
                      // Navigate to following list
                      _showFollowingList();
                    },
                  ),
                ],
              ),
              
              // Follow/Unfollow button (only show if not own profile)
              if (!isOwnProfile && currentUserId != null) ...[
                const SizedBox(height: 20),
                _buildFollowButton(currentUserId, statsProvider),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDynamicStatItem(String label, String value, IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
                color: Theme.of(context).primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFollowButton(String currentUserId, ProfileStatsProvider statsProvider) {
    return Consumer<ProfileStatsProvider>(
      builder: (context, provider, child) {
        final isFollowing = provider.isFollowing(currentUserId, widget.userId);
        
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () async {
              try {
                await provider.toggleFollow(currentUserId, widget.userId);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isFollowing ? 'Unfollowed successfully' : 'Followed successfully',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
      ),
    );
  }
            },
            icon: Icon(
              isFollowing ? Icons.person_remove : Icons.person_add,
              size: 20,
            ),
            label: Text(
              isFollowing ? 'Unfollow' : 'Follow',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: isFollowing 
                  ? Colors.grey[300] 
                  : Theme.of(context).primaryColor,
              foregroundColor: isFollowing 
                  ? Colors.grey[700] 
                  : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showFollowersList() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.people,
                    color: Theme.of(context).primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Followers',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _buildFollowersList(),
            ),
          ],
        ),
      ),
    );
  }

  void _showFollowingList() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
      decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.person_add,
                    color: Theme.of(context).primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Following',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _buildFollowingList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFollowersList() {
    // TODO: Implement followers list
    return const Center(
      child: Text(
        'Followers list coming soon...',
        style: TextStyle(
          color: Colors.grey,
          fontSize: 16,
        ),
      ),
    );
  }

  Widget _buildFollowingList() {
    // TODO: Implement following list
    return const Center(
      child: Text(
        'Following list coming soon...',
        style: TextStyle(
          color: Colors.grey,
          fontSize: 16,
        ),
      ),
    );
  }

  void _showProfileOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
        color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.report, color: Colors.orange),
              title: const Text('Report Profile'),
              onTap: () {
                Navigator.pop(context);
                _showReportDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.red),
              title: const Text('Block User'),
              onTap: () {
                Navigator.pop(context);
                _showBlockDialog();
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showReportDialog() {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;
    
    showDialog(
      context: context,
      builder: (context) => ReportContentDialog(
        contentId: widget.userId,
        contentType: ContentType.profile,
        contentOwnerId: widget.userId,
        reporterId: currentUserId,
      ),
    );
  }

  void _showBlockDialog() {
    final currentUserId = context.read<AuthProviderAuth>().user?.uid;
    if (currentUserId == null) return;
    
    showDialog(
      context: context,
      builder: (context) => BlockUserDialog(
        blockerId: currentUserId,
        blockedUserId: widget.userId,
        blockedUserName: '${widget.profile.firstName} ${widget.profile.lastName}',
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _SliverAppBarDelegate(this.tabBar);

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return tabBar;
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return oldDelegate.tabBar != tabBar;
  }
}




