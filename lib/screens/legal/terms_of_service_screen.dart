import 'package:flutter/material.dart';
import 'package:final_event/config/theme.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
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
                      'End User License Agreement (EULA) and Terms of Service',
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
                      'Effective Date: ${DateTime.now().year}',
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
                'This End User License Agreement ("Agreement") is a legal agreement between you ("User," "you," or "your") and Catalin Cristian ("Company," "we," "our," or "us") governing your use of the Successino Event Management mobile application ("App") and related services.\n\nBy downloading, accessing, or using the App, you agree to be bound by the terms of this Agreement and our Privacy Policy. If you do not agree, do not install or use the App.',
              ),
              
              // Test Section to verify display
              Container(
                margin: const EdgeInsets.only(top: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TEST SECTION - VERIFYING DISPLAY',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'If you can see this section, the display is working correctly.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue[700],
                      ),
                    ),
                  ],
                ),
              ),
              
              // License Grant
              _buildSection(
                '1. License Grant',
                'Subject to your compliance with this Agreement, we grant you a limited, non-exclusive, non-transferable, revocable license to download and use the App for personal, non-commercial purposes on devices you own or control.',
              ),
              
              // No Tolerance for Objectionable Content
              _buildSection(
                '2. No Tolerance for Objectionable Content',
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
                padding: const EdgeInsets.all(16),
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
                    fontSize: 16,
                  ),
                ),
              ),
              
              // User Responsibilities
              _buildSection(
                '3. User Responsibilities',
                'You agree to:',
              ),
              _buildBulletList([
                'Provide accurate, truthful, and current information when registering or interacting with the App',
                'Only post content you own or have legal rights to share',
                'Use the App in compliance with all applicable laws and regulations',
                'Not impersonate others, misrepresent your identity, or attempt to access another user\'s account',
                'Maintain professional conduct in all artist-to-artist interactions',
                'Provide accurate event information and maintain appropriate safety measures',
                'Respect intellectual property rights and obtain necessary licenses',
                'Handle payments and bookings responsibly and transparently',
              ]),
              
              // Reporting and Enforcement
              _buildSection(
                '4. Reporting and Enforcement',
                'If you encounter objectionable content, you may report it through the in-app Report function or by contacting us at Catalincristianstan79@gmail.com.\n\nWe will review all reports promptly and, if necessary, remove the offending content and/or disable the associated account within 24 hours of receiving the report.',
              ),
              
              // Event Management and Artist Connections
              _buildSection(
                '5. Event Management and Artist Connections',
                'The App facilitates event creation, management, and artist-to-artist connections. By using these features, you agree to:',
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
              
              // Account Termination
              _buildSection(
                '6. Account Termination',
                'We reserve the right to suspend or terminate any account that violates this Agreement or poses a risk to other users, the Company, or the integrity of the App.',
              ),
              
              // Intellectual Property Rights
              _buildSection(
                '7. Intellectual Property Rights',
                'The App, including all content, trademarks, and proprietary materials, is owned by Catalin Cristian or its licensors and is protected under copyright, trademark, and other intellectual property laws.',
              ),
              
              // Limitation of Liability
              _buildSection(
                '8. Limitation of Liability',
                'To the maximum extent permitted by law, the Company shall not be liable for any indirect, incidental, special, consequential, or punitive damages, including but not limited to loss of data, profits, or goodwill, arising from your use of the App or user-generated content.',
              ),
              
              // Governing Law
              _buildSection(
                '9. Governing Law',
                'This Agreement shall be governed by and construed in accordance with the laws of Romania, without regard to its conflict of law principles. Any disputes shall be subject to the exclusive jurisdiction of the courts located in Romania.',
              ),
              
              // Changes to This Agreement
              _buildSection(
                '10. Changes to This Agreement',
                'We may update or modify this Agreement at any time. Changes will be effective upon posting in the App or on our website. Continued use of the App after such changes constitutes your acceptance of the revised Agreement.',
              ),
              
              // Contact Information
              _buildSection(
                '11. Contact Information',
                'If you have questions about this Agreement, please contact us at:',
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
                  'By using the App, you acknowledge that you have read, understood, and agree to be bound by these Terms of Service.',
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.black87,
            ),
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
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '• ',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
              Expanded(
                child: Text(
                  item,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
} 
