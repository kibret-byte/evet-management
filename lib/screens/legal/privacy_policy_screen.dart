import 'package:flutter/material.dart';
import 'package:final_event/config/theme.dart';
import 'package:final_event/config/custome_colors.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryColor.withOpacity(0.1),
              Colors.white,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Privacy Policy',
                      style: AppTheme.titleStyle.copyWith(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Last updated: ${DateTime.now().year}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Introduction
              _buildSection(
                'Introduction',
                'This Privacy Policy describes how Successino, developed by Catalin Cristian ("we," "us," "our," or "developer") collects, uses, and shares your personal information when you use our event management mobile application.',
              ),
              
              // Information We Collect
              _buildSection(
                'Information We Collect',
                'We collect the following types of information:',
              ),
              _buildSubSection(
                'Personal Information',
                '• Name, email address, phone number\n• Profile pictures and biographical information\n• User-generated content (events, comments, messages)\n• Payment information (processed securely through RevenueCat)',
              ),
              _buildSubSection(
                'Usage Information',
                '• App usage patterns and preferences\n• Device information and identifiers\n• Log data and analytics\n• Communication data (chat messages, voice recordings)',
              ),
              _buildSubSection(
                'Media Content',
                '• Photos and videos uploaded to the app\n• Audio recordings for voice messages\n• Event images and promotional materials',
              ),
              
              // How We Use Information
              _buildSection(
                'How We Use Your Information',
                'We use your information to:',
              ),
              _buildBulletList([
                'Provide and maintain the event management service',
                'Process payments and manage subscriptions',
                'Enable communication between users',
                'Send notifications about events and updates',
                'Improve our app and user experience',
                'Ensure app security and prevent fraud',
                'Comply with legal obligations',
              ]),
              
              // Information Sharing
              _buildSection(
                'Information Sharing',
                'We do not sell your personal information. We may share your information in the following circumstances:',
              ),
              _buildBulletList([
                'With your consent',
                'To comply with legal requirements',
                'To protect our rights and safety',
                'With service providers (Firebase, RevenueCat) who assist in app operation',
                'In connection with business transfers or mergers',
              ]),
              
              // Data Storage and Security
              _buildSection(
                'Data Storage and Security',
                'Your data is stored securely using Firebase services. We implement appropriate security measures to protect your information, including:',
              ),
              _buildBulletList([
                'Encryption of data in transit and at rest',
                'Secure authentication systems',
                'Regular security assessments',
                'Access controls and monitoring',
              ]),
              
              // Third-Party Services
              _buildSection(
                'Third-Party Services',
                'Our app uses the following third-party services:',
              ),
              _buildSubSection(
                'Firebase (Google)',
                '• Authentication and user management\n• Database storage (Firestore)\n• File storage (Firebase Storage)\n• Analytics and crash reporting',
              ),
              _buildSubSection(
                'RevenueCat',
                '• Subscription management\n• Payment processing\n• Purchase verification',
              ),
              _buildSubSection(
                'Apple Services',
                '• In-App Purchases (processed through App Store)\n• Push Notifications\n• Device identifiers for analytics',
              ),
              
              // Your Rights
              _buildSection(
                'Your Rights',
                'You have the following rights regarding your personal information:',
              ),
              _buildBulletList([
                'Access your personal data',
                'Correct inaccurate information',
                'Delete your account and data',
                'Export your data',
                'Opt out of certain communications',
                'Withdraw consent for data processing',
              ]),
              
              // Data Retention
              _buildSection(
                'Data Retention',
                'We retain your information for as long as your account is active or as needed to provide services. You may request deletion of your data at any time.',
              ),
              
              // Children's Privacy
              _buildSection(
                'Children\'s Privacy',
                'Our app is not intended for children under 13. We do not knowingly collect personal information from children under 13. If you believe we have collected such information, please contact us. For users in the European Union, the minimum age is 16, or 13 with parental consent.',
              ),
              
              // International Transfers
              _buildSection(
                'International Data Transfers',
                'Your information may be transferred to and processed in countries other than your own. We ensure appropriate safeguards are in place for such transfers.',
              ),
              
              // Changes to Policy
              _buildSection(
                'Changes to This Policy',
                'We may update this Privacy Policy from time to time. We will notify you of any changes by posting the new policy in the app and updating the "Last updated" date.',
              ),
              
              // Contact Information
              _buildSection(
                'Contact Us',
                'If you have any questions about this Privacy Policy or our data practices, please contact the developer at:',
              ),
              Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primaryColor.withOpacity(0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Email: Catalincristianstan79@gmail.com',
                      style: AppTheme.bodyStyle.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Support: Catalincristianstan79@gmail.com',
                      style: AppTheme.bodyStyle.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration.copyWith(
        color: Colors.white.withOpacity(0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.subtitleStyle.copyWith(
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: AppTheme.bodyStyle.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildSubSection(String title, String content) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.primaryColor.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.sectionTitleStyle.copyWith(
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: AppTheme.bodyStyle.copyWith(
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletList(List<String> items) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 6, right: 8),
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Text(
                  item,
                  style: AppTheme.bodyStyle.copyWith(height: 1.5),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
} 
