import 'package:flutter/material.dart';

class TermsDialogUtils {
  static void showTermsAndConditions(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            constraints: const BoxConstraints(
              maxWidth: 600,
              maxHeight: 700,
            ),
            child: Column(
              children: [
                // Professional Header
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Terms and Conditions',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'End User License Agreement (EULA)',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withOpacity(0.9),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: Colors.white),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ),

                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Effective Date
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today,
                                  color: Colors.grey[600], size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Effective Date: ${DateTime.now().toString().split(' ')[0]}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[700],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        _buildSection(
                          'Introduction',
                          'This End User License Agreement ("Agreement") is a legal agreement between you ("User," "you," or "your") and Successino ("Company," "we," "our," or "us") governing your use of the Successino mobile application ("App") and related services.',
                          Icons.info_outline,
                        ),

                        const SizedBox(height: 16),

                        _buildSection(
                          'Agreement',
                          'By downloading, accessing, or using the App, you agree to be bound by the terms of this Agreement and our Privacy Policy. If you do not agree, do not install or use the App.',
                          Icons.check_circle_outline,
                        ),

                        const SizedBox(height: 24),

                        _buildMainSection(
                          '1',
                          'License Grant',
                          'Subject to your compliance with this Agreement, we grant you a limited, non-exclusive, non-transferable, revocable license to download and use the App for personal, non-commercial purposes on devices you own or control.',
                          Icons.verified_user_outlined,
                        ),

                        _buildMainSection(
                          '2',
                          'No Tolerance for Objectionable Content',
                          'We maintain a zero-tolerance policy toward objectionable content or abusive users. Prohibited content includes, but is not limited to:',
                          Icons.block_outlined,
                          isWarning: true,
                        ),

                        // Warning Box
                        Container(
                          margin: const EdgeInsets.only(left: 32, top: 8, bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red[200]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded,
                                      color: Colors.red[700], size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Prohibited Content:',
                                      style: TextStyle(
                                        color: Colors.red[700],
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildBulletList([
                                'Hate speech, harassment, or bullying',
                                'Sexually explicit, obscene, or pornographic material',
                                'Threats, promotion of violence, or dangerous activities',
                                'Spam, fraudulent, or misleading content',
                                'Content that violates applicable laws or infringes on third-party rights',
                              ]),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.red[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '⚠️ Violation of this policy may result in immediate removal of the content and suspension or permanent termination of the user\'s account without prior notice.',
                                  style: TextStyle(
                                    color: Colors.red[800],
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        _buildMainSection(
                          '3',
                          'User Responsibilities',
                          'You agree to:',
                          Icons.person_outline,
                        ),

                        Container(
                          margin: const EdgeInsets.only(left: 32, top: 8, bottom: 16),
                          child: _buildBulletList([
                            'Provide accurate, truthful, and current information when registering or interacting with the App',
                            'Only post content you own or have legal rights to share',
                            'Use the App in compliance with all applicable laws and regulations',
                            'Not impersonate others, misrepresent your identity, or attempt to access another user\'s account',
                          ]),
                        ),

                        _buildMainSection(
                          '4',
                          'Reporting and Enforcement',
                          'If you encounter objectionable content, you may report it through the in-app Report function or by contacting us at Catalindelaverona@icloud.com.',
                          Icons.report_outlined,
                        ),

                        Container(
                          margin: const EdgeInsets.only(left: 32, top: 8, bottom: 16),
                          child: Text(
                            'We will review all reports promptly and, if necessary, remove the offending content and/or disable the associated account within 24 hours of receiving the report.',
                            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                          ),
                        ),

                        _buildMainSection(
                          '5',
                          'Account Termination',
                          'We reserve the right to suspend or terminate any account that violates this Agreement or poses a risk to other users, the Company, or the integrity of the App.',
                          Icons.account_circle_outlined,
                        ),

                        _buildMainSection(
                          '6',
                          'Intellectual Property Rights',
                          'The App, including all content, trademarks, and proprietary materials, is owned by Successino or its licensors and is protected under copyright, trademark, and other intellectual property laws.',
                          Icons.copyright_outlined,
                        ),

                        _buildMainSection(
                          '7',
                          'Limitation of Liability',
                          'To the maximum extent permitted by law, the Company shall not be liable for any indirect, incidental, special, consequential, or punitive damages, including but not limited to loss of data, profits, or goodwill, arising from your use of the App or user-generated content.',
                          Icons.gavel_outlined,
                        ),

                        _buildMainSection(
                          '8',
                          'Governing Law',
                          'This Agreement shall be governed by and construed in accordance with the laws of the United States, without regard to its conflict of law principles. Any disputes shall be subject to the exclusive jurisdiction of the courts located in the United States.',
                          Icons.balance_outlined,
                        ),

                        _buildMainSection(
                          '9',
                          'Changes to This Agreement',
                          'We may update or modify this Agreement at any time. Changes will be effective upon posting in the App or on our website. Continued use of the App after such changes constitutes your acceptance of the revised Agreement.',
                          Icons.edit_outlined,
                        ),

                        const SizedBox(height: 24),

                        // Agreement Box
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.green[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle,
                                  color: Colors.green[700], size: 28),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  'By using the App, you acknowledge that you have read, understood, and agree to be bound by these Terms of Service.',
                                  style: TextStyle(
                                    color: Colors.green[700],
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Footer Actions
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'I Understand',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildSection(
      String title, String content, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.grey[600], size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
      ],
    );
  }

  static Widget _buildMainSection(
      String number, String title, String content, IconData icon,
      {bool isWarning = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isWarning ? Colors.red[100] : Colors.blue[100],
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  number,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isWarning ? Colors.red[700] : Colors.blue[700],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              icon,
              color: isWarning ? Colors.red[600] : Colors.blue[600],
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isWarning ? Colors.red[700] : Colors.blue[700],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          content,
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
      ],
    );
  }

  static Widget _buildBulletList(List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items
          .map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Colors.grey,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style:
                            const TextStyle(fontSize: 14, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
    );
  }
}
