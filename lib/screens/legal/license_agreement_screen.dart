import 'package:flutter/material.dart';
import 'package:final_event/config/theme.dart';

class LicenseAgreementScreen extends StatelessWidget {
  const LicenseAgreementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('License Agreement'),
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
                      'End User License Agreement (EULA)',
                      style: AppTheme.titleStyle.copyWith(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Successino Event Management Application',
                      style: AppTheme.subtitleStyle.copyWith(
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
              
              // Preamble
              _buildSection(
                'PREAMBLE',
                'This End User License Agreement ("EULA") is a legal agreement between you ("User," "you," or "your") and Catalin Cristian ("Licensor," "we," "us," or "our") for the Successino Event Management mobile application software product, which includes computer software and may include associated media, printed materials, and "online" or electronic documentation ("Software Product").',
              ),
              
              // Agreement
              _buildSection(
                '1. AGREEMENT TO LICENSE',
                'By downloading, installing, copying, or otherwise using the Software Product, you agree to be bound by the terms of this EULA. If you do not agree to the terms of this EULA, do not install or use the Software Product.',
              ),
              
              // Grant of License
              _buildSection(
                '2. GRANT OF LICENSE',
                'Subject to the terms and conditions of this EULA, Licensor hereby grants you a limited, non-exclusive, non-transferable, revocable license to:',
              ),
              _buildBulletList([
                'Download and install the Software Product on your personal mobile device(s)',
                'Use the Software Product solely for your personal, non-commercial purposes',
                'Access and use the features and services provided through the Software Product',
                'Create and manage event-related content within the Software Product',
              ]),
              
              // License Restrictions
              _buildSection(
                '3. LICENSE RESTRICTIONS',
                'You may NOT:',
              ),
              _buildBulletList([
                'Copy, modify, adapt, alter, translate, or create derivative works of the Software Product',
                'Reverse engineer, decompile, disassemble, or otherwise attempt to derive the source code of the Software Product',
                'Remove, alter, or obscure any copyright, trademark, or other proprietary notices',
                'Use the Software Product for any commercial purpose without written permission',
                'Distribute, sublicense, lease, rent, or sell the Software Product',
                'Use the Software Product to violate any applicable laws or regulations',
                'Attempt to gain unauthorized access to the Software Product or related systems',
                'Use the Software Product to harm, harass, or defame others',
              ]),
              
              // Intellectual Property
              _buildSection(
                '4. INTELLECTUAL PROPERTY RIGHTS',
                'The Software Product and all content, features, and functionality are owned by Licensor and are protected by copyright, trademark, patent, trade secret, and other intellectual property laws. This EULA grants you no rights to the Software Product other than as expressly set forth herein.',
              ),
              
              // User Content
              _buildSection(
                '5. USER-GENERATED CONTENT',
                'You retain ownership of content you create and share through the Software Product. By posting content, you grant us a worldwide, non-exclusive, royalty-free license to use, display, and distribute your content within the Software Product.',
              ),
              _buildSubSection(
                'Content Standards',
                'You agree that all content you post will:',
              ),
              _buildBulletList([
                'Be accurate and truthful',
                'Not violate any applicable laws or regulations',
                'Not infringe on the rights of others',
                'Not contain harmful, offensive, or inappropriate material',
                'Not contain spam or misleading information',
              ]),
              
              // NEW: Zero Tolerance Policy for Objectionable Content
              _buildSubSection(
                'Zero Tolerance for Objectionable Content',
                'We maintain a zero-tolerance policy toward objectionable content or abusive users. Prohibited content includes, but is not limited to:',
              ),
              _buildBulletList([
                'Hate speech, harassment, or bullying',
                'Sexually explicit, obscene, or pornographic material',
                'Threats, promotion of violence, or dangerous activities',
                'Spam, fraudulent, or misleading content',
                'Content that violates applicable laws or infringes on third-party rights',
              ]),
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Text(
                  'Violation of this policy may result in immediate removal of the content and suspension or permanent termination of the user\'s account without prior notice.',
                  style: TextStyle(
                    color: Colors.red[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              
              _buildSubSection(
                'User Responsibilities',
                'You agree to:',
              ),
              _buildBulletList([
                'Provide accurate, truthful, and current information when registering or interacting with the Software Product',
                'Only post content you own or have legal rights to share',
                'Use the Software Product in compliance with all applicable laws and regulations',
                'Not impersonate others, misrepresent your identity, or attempt to access another user\'s account',
                'Maintain professional conduct in all artist-to-artist interactions',
                'Provide accurate event information and maintain appropriate safety measures',
                'Respect intellectual property rights and obtain necessary licenses',
                'Handle payments and bookings responsibly and transparently',
              ]),
              
              _buildSubSection(
                'Content Moderation and Enforcement',
                'We actively moderate all user-generated content and reserve the right to:',
              ),
              _buildBulletList([
                'Remove any content that violates our guidelines',
                'Suspend or permanently ban users who post objectionable content',
                'Report illegal content to appropriate authorities',
                'Take action within 24 hours of receiving content reports',
                'Use automated and manual content filtering systems',
                'Provide transparency about moderation decisions',
              ]),
              
              // NEW: Event Management and Artist Connections
              _buildSection(
                '6. EVENT MANAGEMENT AND ARTIST CONNECTIONS',
                'The Software Product facilitates event creation, management, and artist-to-artist connections. By using these features, you agree to the following terms:',
              ),
              
              _buildSubSection(
                'Event Creation and Management',
                'When creating or managing events, you agree to:',
              ),
              _buildBulletList([
                'Provide accurate and truthful event information',
                'Ensure events comply with all applicable laws and regulations',
                'Obtain necessary permits and licenses for events',
                'Maintain appropriate safety measures and insurance coverage',
                'Respect venue rules and local ordinances',
                'Provide clear cancellation and refund policies',
                'Handle attendee data in compliance with privacy laws',
                'Not create events that promote illegal activities or harm',
              ]),
              
              _buildSubSection(
                'Artist Profiles and Bookings',
                'When creating artist profiles or booking services, you agree to:',
              ),
              _buildBulletList([
                'Provide accurate representation of skills and experience',
                'Use authentic photos and media content',
                'Maintain professional conduct in all interactions',
                'Honor booking commitments and agreements',
                'Provide quality services as advertised',
                'Respect intellectual property rights of others',
                'Not misrepresent qualifications or experience',
                'Handle client communications professionally',
              ]),
              
              _buildSubSection(
                'Artist-to-Artist Connections',
                'When connecting with other artists, you agree to:',
              ),
              _buildBulletList([
                'Maintain professional and respectful communication',
                'Respect artistic differences and creative boundaries',
                'Collaborate in good faith and mutual respect',
                'Protect shared intellectual property appropriately',
                'Not engage in competitive sabotage or defamation',
                'Respect confidentiality of shared information',
                'Handle disputes professionally and amicably',
                'Support the artistic community positively',
              ]),
              
              _buildSubSection(
                'Event Safety and Liability',
                'Event organizers and participants acknowledge:',
              ),
              _buildBulletList([
                'Event organizers are responsible for event safety',
                'Participants attend events at their own risk',
                'The Software Product is not liable for event-related incidents',
                'Users must comply with event safety guidelines',
                'Emergency procedures must be clearly communicated',
                'Age restrictions and ID requirements must be enforced',
                'Security measures should be appropriate for event size',
                'Insurance coverage is the responsibility of organizers',
              ]),
              
              _buildSubSection(
                'Payment and Financial Terms',
                'For paid events and services:',
              ),
              _buildBulletList([
                'All payments must be processed through approved methods',
                'Clear pricing and fee structures must be disclosed',
                'Refund policies must be clearly stated',
                'Tax obligations are the responsibility of service providers',
                'The Software Product may charge service fees as disclosed',
                'Disputes over payments should be resolved directly',
                'Chargebacks and fraud will be investigated',
                'Financial records should be maintained appropriately',
              ]),
              
              _buildSubSection(
                'Intellectual Property in Events',
                'Regarding intellectual property at events:',
              ),
              _buildBulletList([
                'Event organizers must respect performer rights',
                'Recording and photography policies must be clear',
                'Copyright and licensing must be properly obtained',
                'Original content creators retain their rights',
                'Unauthorized use of content is prohibited',
                'Performance rights must be properly licensed',
                'Attendee-generated content rights must be clarified',
                'Disputes over IP should be resolved professionally',
              ]),
              
              // Subscription Services (renumbered)
              _buildSection(
                '7. SUBSCRIPTION SERVICES',
                'The Software Product offers premium subscription services. By subscribing, you agree to:',
              ),
              _buildBulletList([
                'Pay all applicable fees and taxes',
                'Automatic renewal unless cancelled at least 24 hours before the end of the current period',
                'Manage subscriptions through your device\'s account settings',
                'No refunds except as required by law or store policies',
                'Subscription terms may change with notice',
              ]),
              
              // Privacy and Data
              _buildSection(
                '8. PRIVACY AND DATA COLLECTION',
                'Your privacy is important to us. Our collection and use of your information is governed by our Privacy Policy, which is incorporated into this EULA by reference. By using the Software Product, you consent to our collection and use of your information as described in our Privacy Policy.',
              ),
              
              // Third-Party Services
              _buildSection(
                '9. THIRD-PARTY SERVICES',
                'The Software Product integrates with third-party services including:',
              ),
              _buildBulletList([
                'Firebase (Google) for authentication and data storage',
                'RevenueCat for subscription management',
                'Apple Services for in-app purchases and notifications',
                'Google Play Services for Android functionality',
              ]),
              _buildSubSection(
                'Third-Party Terms',
                'Your use of third-party services is subject to their respective terms of service and privacy policies.',
              ),
              
              // Updates and Modifications
              _buildSection(
                '10. UPDATES AND MODIFICATIONS',
                'Licensor may provide updates, modifications, or replacements to the Software Product. This EULA will govern any such updates unless they are accompanied by a separate license agreement.',
              ),
              
              // Termination
              _buildSection(
                '11. TERMINATION',
                'This EULA is effective until terminated. You may terminate this EULA at any time by deleting the Software Product from your device. Licensor may terminate this EULA immediately if you fail to comply with any of its terms. Upon termination, you must cease all use of the Software Product and delete all copies.',
              ),
              
              // Disclaimer of Warranties
              _buildSection(
                '12. DISCLAIMER OF WARRANTIES',
                'THE SOFTWARE PRODUCT IS PROVIDED "AS IS" AND "AS AVAILABLE" WITHOUT WARRANTIES OF ANY KIND, EITHER EXPRESS OR IMPLIED. TO THE FULLEST EXTENT PERMITTED BY APPLICABLE LAW, LICENSOR DISCLAIMS ALL WARRANTIES, INCLUDING BUT NOT LIMITED TO:',
              ),
              _buildBulletList([
                'WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE',
                'WARRANTIES OF NON-INFRINGEMENT',
                'WARRANTIES THAT THE SOFTWARE PRODUCT WILL MEET YOUR REQUIREMENTS',
                'WARRANTIES THAT THE SOFTWARE PRODUCT WILL BE UNINTERRUPTED OR ERROR-FREE',
                'WARRANTIES REGARDING THE ACCURACY OR RELIABILITY OF ANY INFORMATION',
              ]),
              
              // Limitation of Liability
              _buildSection(
                '13. LIMITATION OF LIABILITY',
                'TO THE FULLEST EXTENT PERMITTED BY APPLICABLE LAW, IN NO EVENT SHALL LICENSOR BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL, OR PUNITIVE DAMAGES, INCLUDING BUT NOT LIMITED TO:',
              ),
              _buildBulletList([
                'LOSS OF PROFITS, DATA, OR USE',
                'BUSINESS INTERRUPTION',
                'PERSONAL INJURY OR PROPERTY DAMAGE',
                'EMOTIONAL DISTRESS',
                'ANY OTHER DAMAGES ARISING OUT OF OR RELATING TO THIS EULA OR THE SOFTWARE PRODUCT',
              ]),
              
              // Indemnification
              _buildSection(
                '14. INDEMNIFICATION',
                'You agree to indemnify and hold harmless Licensor from any claims, damages, losses, or expenses (including reasonable attorneys\' fees) arising out of or relating to your use of the Software Product or violation of this EULA.',
              ),
              
              // Export Control
              _buildSection(
                '15. EXPORT CONTROL',
                'You agree to comply with all applicable export control laws and regulations. You may not export or re-export the Software Product in violation of any applicable laws or regulations.',
              ),
              
              // Governing Law
              _buildSection(
                '16. GOVERNING LAW',
                'This EULA is governed by the laws of the jurisdiction where our company is incorporated, without regard to conflict of law principles. Any disputes arising from this EULA will be resolved in the courts of that jurisdiction.',
              ),
              
              // Severability
              _buildSection(
                '17. SEVERABILITY',
                'If any provision of this EULA is found to be unenforceable or invalid, the remaining provisions will continue in full force and effect.',
              ),
              
              // Entire Agreement
              _buildSection(
                '18. ENTIRE AGREEMENT',
                'This EULA, together with our Terms of Service and Privacy Policy, constitutes the entire agreement between you and Licensor regarding the Software Product.',
              ),
              
              // Contact Information
              _buildSection(
                '19. CONTACT INFORMATION',
                'If you have questions about this License Agreement, please contact us at:',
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
                      'Company: Catalin Cristian',
                      style: AppTheme.bodyStyle.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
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
              
              // Agreement Acknowledgment
              Container(
                margin: const EdgeInsets.only(top: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: Text(
                  'By using the Software Product, you acknowledge that you have read, understood, and agree to be bound by this End User License Agreement.',
                  style: TextStyle(
                    color: Colors.green[700],
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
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
              fontWeight: FontWeight.bold,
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
            style: AppTheme.bodyStyle.copyWith(
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: AppTheme.bodyStyle.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletList(List<String> items) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '• ',
                style: AppTheme.bodyStyle.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
              Expanded(
                child: Text(
                  item,
                  style: AppTheme.bodyStyle.copyWith(height: 1.6),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
} 
