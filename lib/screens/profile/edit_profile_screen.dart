import 'package:final_event/screens/profile/review_profile_screen.dart';
import 'package:final_event/screens/profile/tabs/gallery_tab.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_event/models/artist_profile.dart';
import '../../providers/auth_provider.dart';
import 'package:final_event/providers/profile_provider.dart';
import 'package:final_event/screens/profile/tabs/profile_details_tab.dart';
import 'package:final_event/screens/profile/tabs/profile_summary_tab.dart';
import 'package:final_event/screens/profile/tabs/skills_tab.dart';
import 'package:final_event/screens/profile/tabs/experience_tab.dart';

import '../../config/app_routes.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final Map<String, dynamic> _profileData = {};
  final Map<String, bool> _tabValidation = {
    'details': false,
    'summary': false,
    'skills': false,
    'experience': false,
    'gallery': false,
  };
  int _currentStep = 0;
  bool _isSubmitting = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    // Initialize data from current profile
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProfileData();
    });
  }

  void _initializeProfileData() {
    final profile = context.read<ProfileProvider>().currentUserProfile;
    if (profile != null) {
      // Pre-populate data from existing profile
      _profileData['details'] = {
        'firstName': profile.firstName,
        'lastName': profile.lastName,
        'email': profile.email,
        'phoneNumber': profile.phoneNumber,
        'birthDate': profile.birthDate,
        'address1': profile.address1,
        'address2': profile.address2,
        'cityName': profile.cityName,
        'region': profile.region,
        'state': profile.state,
        'zipCode': profile.zipCode,
      };

      if (profile.summary != null) {
        _profileData['summary'] = {
          'title': profile.summary!.title,
          'description': profile.summary!.description,
          'pictureUrl': profile.summary!.pictureUrl,
          'videoUrl': profile.summary!.videoUrl,
        };
      }

      _profileData['skills'] = {'skills': profile.skills};
      _profileData['experience'] = {'experiences': profile.experiences.map((e) => e.toMap()).toList()};
      _profileData['gallery'] = {
        'pictureUrls': profile.gallary.pictureUrls,
        'videoUrls': profile.gallary.videoUrls,
      };

      // Set validation status for pre-populated data
      setState(() {
        _tabValidation['details'] = _validateDetailsData(_profileData['details']);
        _tabValidation['summary'] = _validateSummaryData(_profileData['summary']);
        _tabValidation['skills'] = profile.skills.isNotEmpty;
        _tabValidation['experience'] = true; // Experience is optional
        _tabValidation['gallery'] = true; // Gallery is optional
        _isInitialized = true;
      });
    }
  }

  bool _validateDetailsData(Map<String, dynamic>? data) {
    if (data == null) return false;
    return data['firstName']?.isNotEmpty == true &&
        data['lastName']?.isNotEmpty == true &&
        data['email']?.isNotEmpty == true;
  }

  bool _validateSummaryData(Map<String, dynamic>? data) {
    if (data == null) return false;
    return data['title']?.isNotEmpty == true &&
        data['description']?.isNotEmpty == true &&
        (data['description']?.length ?? 0) >= 50;
  }

  void _handleValidationChanged(String tab, bool isValid) {

    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        // Safe to update state here
        setState(() {
          _tabValidation[tab] = isValid;
        });
      });
    });

  }

  void _handleDataChanged(String tab, Map<String, dynamic> data) {
    setState(() {
      _profileData[tab] = data;
    });
  }

  Future<void> _handleStepContinue() async {
    if (_currentStep < 4) {
      if (!_tabValidation.values.elementAt(_currentStep)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please complete the current section before proceeding')),
        );
        return;
      }

      setState(() {
        _currentStep++;
      });
      return;
    }

    // Final step - show confirmation dialog
    _navigateToReviewScreen();
  }

  void _navigateToReviewScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileReviewScreen(
          profileData: _profileData,
          onSave: _saveProfile,
          onEdit: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Profile Information'),
        content: const Text(
          'Are you sure the entered information is correct? This profile will be visible to others.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('No, Edit Again'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _saveProfile();
            },
            child: const Text('Yes, Save Profile'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProfile() async {
    final userId = context.read<AuthProviderAuth>().user?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not authenticated')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final profileProvider = context.read<ProfileProvider>();

      // Prepare complete profile data
      final completeData = {
        'details': _profileData['details'] ?? {},
        'summary': _profileData['summary'] ?? {},
        'skills': _profileData['skills']?['skills'] ?? [],
        'experiences': _profileData['experience']?['experiences'] ?? [],
        'gallery': _profileData['gallery'] ?? {},
      };

      // Update profile using provider
      await profileProvider.updateProfile(userId, completeData);

      // Reload current user profile
      await profileProvider.loadCurrentUserProfile(userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully')),
        );
        // Navigator.pop(context);
        Navigator.pushNamed(context, AppRoutes.profile);

      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _handleStepCancel() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().currentUserProfile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: _isSubmitting
          ? const Center(child: CircularProgressIndicator())
          : Stepper(
        currentStep: _currentStep,
        onStepContinue: _handleStepContinue,
        onStepCancel: _handleStepCancel,
        controlsBuilder: (context, details) {
          final bool isLastStep = _currentStep == 4;
          final bool isValid = _tabValidation.values.elementAt(_currentStep);

          return Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isValid ? details.onStepContinue : null,
                    child: Text(isLastStep ? 'Review & Save' : 'Continue'),
                  ),
                ),
                if (_currentStep > 0)
                  TextButton(
                    onPressed: details.onStepCancel,
                    child: const Text('Back'),
                  ),
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('Personal Details'),
            content: ProfileDetailsTab(
              profile: profile,
              onValidationChanged: (isValid) => _handleValidationChanged('details', isValid),
              onDataChanged: (data) => _handleDataChanged('details', data),
            ),
            isActive: _currentStep >= 0,
            state: _tabValidation['details'] == true
                ? StepState.complete
                : StepState.indexed,
          ),
          Step(
            title: const Text('Profile Summary'),
            content: ProfileSummaryTab(
              profile: profile,
              onValidationChanged: (isValid) => _handleValidationChanged('summary', isValid),
              onDataChanged: (data) => _handleDataChanged('summary', data),
            ),
            isActive: _currentStep >= 1,
            state: _tabValidation['summary'] == true
                ? StepState.complete
                : StepState.indexed,
          ),
          Step(
            title: const Text('Skills'),
            content: SkillsTab(
              profile: profile,
              onValidationChanged: (isValid) => _handleValidationChanged('skills', isValid),
              onDataChanged: (data) => _handleDataChanged('skills', data),
            ),
            isActive: _currentStep >= 2,
            state: _tabValidation['skills'] == true
                ? StepState.complete
                : StepState.indexed,
          ),
          Step(
            title: const Text('Experience'),
            content: ExperienceTab(
              profile: profile,
              onValidationChanged: (isValid) => _handleValidationChanged('experience', isValid),
              onDataChanged: (data) => _handleDataChanged('experience', data),
            ),
            isActive: _currentStep >= 3,
            state: _tabValidation['experience'] == true
                ? StepState.complete
                : StepState.indexed,
          ),
          Step(
            title: const Text('Gallery'),
            content: GalleryTab(
              profile: profile,
              onValidationChanged: (isValid) => _handleValidationChanged('gallery', isValid),
              onDataChanged: (data) => _handleDataChanged('gallery', data),
            ),
            isActive: _currentStep >= 4,
            state: _tabValidation['gallery'] == true
                ? StepState.complete
                : StepState.indexed,
          ),
        ],
      ),
    );
  }
}
