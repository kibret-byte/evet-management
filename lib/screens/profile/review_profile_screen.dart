import 'package:flutter/material.dart';
import 'package:final_event/widgets/common/cached_profile_image.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import '../../utils/safe_context.dart';
import '../../utils/print_cleanup.dart';

class ProfileReviewScreen extends StatefulWidget {
  final Map<String, dynamic> profileData;
  final Function onSave;
  final Function onEdit;

  const ProfileReviewScreen({
    super.key,
    required this.profileData,
    required this.onSave,
    required this.onEdit,
  });

  @override
  State<ProfileReviewScreen> createState() => _ProfileReviewScreenState();
}

class _ProfileReviewScreenState extends State<ProfileReviewScreen> {
  VideoPlayerController? _profileVideoController;
  bool _isProfileVideoPlaying = false;
  bool _isProfileVideoInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeProfileVideo();
  }

  @override
  void dispose() {
    _profileVideoController?.dispose();
    super.dispose();
  }

  Future<void> _initializeProfileVideo() async {
    final summaryData = widget.profileData['summary'] ?? {};
    final videoUrl = summaryData['videoUrl'];

    if (videoUrl != null &&
        videoUrl.isNotEmpty &&
        (videoUrl.startsWith('http://') || videoUrl.startsWith('https://'))) {
      try {
        final controller = VideoPlayerController.network(videoUrl);
        await controller.initialize();

        if (mounted) {
          setState(() {
            _profileVideoController = controller;
            _isProfileVideoInitialized = true;
          });
        }
      } catch (e) {
        PrintCleanup.logError('Initializing profile video', e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailsData = widget.profileData['details'] ?? {};
    final summaryData = widget.profileData['summary'] ?? {};
    final skillsData = widget.profileData['skills']?['skills'] ?? [];
    final experiencesData = widget.profileData['experience']?['experiences'] ?? [];
    final galleryData = widget.profileData['gallery'] ?? {};

    // Validate URLs for gallery
    final List<String> validPictureUrls = (galleryData['pictureUrls'] as List<dynamic>? ?? [])
        .where((url) => url != null &&
        url.toString().isNotEmpty &&
        (url.toString().startsWith('http://') || url.toString().startsWith('https://')))
        .map((url) => url.toString())
        .toList();

    final List<String> validVideoUrls = (galleryData['videoUrls'] as List<dynamic>? ?? [])
        .where((url) => url != null &&
        url.toString().isNotEmpty &&
        (url.toString().startsWith('http://') || url.toString().startsWith('https://')))
        .map((url) => url.toString())
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Profile'),
        actions: [
          TextButton(
            onPressed: () => widget.onSave(),
            child: const Text(
              'SAVE',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                'Review Your Profile',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Please review your profile information before saving',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Personal Details Section
            _buildSectionHeader(context, 'Personal Details', 0),
            _buildDetailItem('Name', '${detailsData['firstName'] ?? ''} ${detailsData['lastName'] ?? ''}'),
            _buildDetailItem('Email', detailsData['email'] ?? ''),
            _buildDetailItem('Phone', detailsData['phoneNumber'] ?? 'Not provided'),
            if (detailsData['birthDate'] != null)
              _buildDetailItem('Birth Date', DateFormat('MM/dd/yyyy').format(detailsData['birthDate'])),
            _buildDetailItem('Address', _formatAddress(detailsData)),
            const SizedBox(height: 16),

            // Profile Summary Section
            _buildSectionHeader(context, 'Profile Summary', 1),
            Center(
              child: Column(
                children: [
                  if (summaryData['pictureUrl'] != null && summaryData['pictureUrl'].isNotEmpty)
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).primaryColor,
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: CachedProfileImage(
                          imageUrl: summaryData['pictureUrl'],
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _buildDetailItem('Professional Title', summaryData['title'] ?? ''),
            _buildDetailItem('About Me', summaryData['description'] ?? '', isMultiLine: true),

            // Profile Video Player
            if (_isProfileVideoInitialized && _profileVideoController != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4, top: 8),
                    child: Text(
                      'Profile Video',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AspectRatio(
                            aspectRatio: _profileVideoController!.value.aspectRatio,
                            child: VideoPlayer(_profileVideoController!),
                          ),
                          if (!_isProfileVideoPlaying)
                            Container(
                              color: Colors.black.withOpacity(0.3),
                              child: const Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 64,
                              ),
                            ),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  if (_profileVideoController!.value.isPlaying) {
                                    _profileVideoController!.pause();
                                    _isProfileVideoPlaying = false;
                                  } else {
                                    _profileVideoController!.play();
                                    _isProfileVideoPlaying = true;
                                  }
                                });
                              },
                              child: Container(
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            else if (summaryData['videoUrl'] != null && summaryData['videoUrl'].isNotEmpty)
              _buildDetailItem('Profile Video', 'Video available but cannot be previewed', isMultiLine: false),

            const SizedBox(height: 16),

            // Skills Section
            _buildSectionHeader(context, 'Skills', 2),
            if (skillsData.isEmpty)
              const Text('No skills added')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List<Widget>.from(
                  skillsData.map(
                        (skill) => Chip(
                      label: Text(skill),
                      backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                      labelStyle: TextStyle(
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Experience Section
            _buildSectionHeader(context, 'Experience', 3),
            if (experiencesData.isEmpty)
              const Text('No experience added')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: experiencesData.length,
                itemBuilder: (context, index) {
                  final exp = experiencesData[index];

                  // Handle different data formats for dates
                  DateTime? fromDate;
                  if (exp['fromDate'] != null) {
                    if (exp['fromDate'] is DateTime) {
                      fromDate = exp['fromDate'];
                    } else if (exp['fromDate'] is Map && exp['fromDate']['_seconds'] != null) {
                      fromDate = DateTime.fromMillisecondsSinceEpoch(exp['fromDate']['_seconds'] * 1000);
                    } else if (exp['fromDate'] is int) {
                      fromDate = DateTime.fromMillisecondsSinceEpoch(exp['fromDate']);
                    } else {
                      // Try to parse as Timestamp
                      try {
                        fromDate = DateTime.parse(exp['fromDate'].toString());
                      } catch (e) {
                        PrintCleanup.logError('Parsing fromDate', e);
                        fromDate = DateTime.now();
                      }
                    }
                  } else {
                    fromDate = DateTime.now();
                  }

                  DateTime? toDate;
                  if (exp['toDate'] != null) {
                    if (exp['toDate'] is DateTime) {
                      toDate = exp['toDate'];
                    } else if (exp['toDate'] is Map && exp['toDate']['_seconds'] != null) {
                      toDate = DateTime.fromMillisecondsSinceEpoch(exp['toDate']['_seconds'] * 1000);
                    } else if (exp['toDate'] is int) {
                      toDate = DateTime.fromMillisecondsSinceEpoch(exp['toDate']);
                    } else {
                      // Try to parse as Timestamp
                      try {
                        toDate = DateTime.parse(exp['toDate'].toString());
                      } catch (e) {
                        PrintCleanup.logError('Parsing toDate', e);
                        // Leave as null for "Present"
                      }
                    }
                  }

                  // Get employment type
                  String employmentType = 'Full-time';
                  if (exp['employmentType'] != null) {
                    final type = exp['employmentType'].toString();
                    switch (type) {
                      case 'fullTime':
                        employmentType = 'Full-time';
                        break;
                      case 'partTime':
                        employmentType = 'Part-time';
                        break;
                      case 'contract':
                        employmentType = 'Contract';
                        break;
                      case 'internship':
                        employmentType = 'Internship';
                        break;
                      case 'freelance':
                        employmentType = 'Freelance';
                        break;
                      default:
                        employmentType = type;
                    }
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exp['title'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(exp['employer'] ?? ''),
                          Row(
                            children: [
                              Text(
                                employmentType,
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _formatDateRange(fromDate!, toDate),
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          if (exp['cityName'] != null && exp['cityName'].isNotEmpty)
                            Text(
                              '${exp['cityName']}, ${exp['country'] ?? ''}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 16),

            // Gallery Section
            _buildSectionHeader(context, 'Gallery', 4),

            // Photos Gallery
            const Padding(
              padding: EdgeInsets.only(bottom: 8, top: 4),
              child: Text(
                'Photos',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),

            if (validPictureUrls.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text('No photos added'),
              )
            else
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                height: 120,
                child: GridView.builder(
                  scrollDirection: Axis.horizontal,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 1,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1,
                  ),
                  itemCount: validPictureUrls.length,
                  itemBuilder: (context, index) {
                    final url = validPictureUrls[index];
                    return Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedProfileImage(
                          imageUrl: url,
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Videos Gallery
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Videos',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),

            if (validVideoUrls.isEmpty)
              const Text('No videos added')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: validVideoUrls.length,
                itemBuilder: (context, index) {
                  final url = validVideoUrls[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(
                          Icons.play_circle_fill,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      title: Text(
                        'Video ${index + 1}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        url,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        // Show video preview dialog
                        _showVideoPreviewDialog(context, url);
                      },
                    ),
                  );
                },
              ),

            const SizedBox(height: 32),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => widget.onEdit(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Edit Profile'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => widget.onSave(),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Save Profile'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, int stepIndex) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${stepIndex + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const Divider(),
      ],
    );
  }

  Widget _buildDetailItem(String label, String value, {bool isMultiLine = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.isEmpty ? 'Not provided' : value,
            style: TextStyle(
              fontSize: isMultiLine ? 14 : 16,
              color: value.isEmpty ? Colors.grey : Colors.black,
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  String _formatAddress(Map<String, dynamic> details) {
    final parts = <String>[];

    if (details['address1'] != null && details['address1'].isNotEmpty) {
      parts.add(details['address1']);
    }

    if (details['address2'] != null && details['address2'].isNotEmpty) {
      parts.add(details['address2']);
    }

    final cityStateZip = <String>[];
    if (details['cityName'] != null && details['cityName'].isNotEmpty) {
      cityStateZip.add(details['cityName']);
    }

    if (details['state'] != null && details['state'].isNotEmpty) {
      cityStateZip.add(details['state']);
    }

    if (details['zipCode'] != null && details['zipCode'].isNotEmpty) {
      cityStateZip.add(details['zipCode']);
    }

    if (cityStateZip.isNotEmpty) {
      parts.add(cityStateZip.join(', '));
    }

    if (details['region'] != null && details['region'].isNotEmpty) {
      parts.add(details['region']);
    }

    return parts.isEmpty ? 'Not provided' : parts.join('\n');
  }

  String _formatDateRange(DateTime fromDate, DateTime? toDate) {
    final from = DateFormat('MM/yyyy').format(fromDate);
    final to = toDate != null ? DateFormat('MM/yyyy').format(toDate) : 'Present';
    return '$from - $to';
  }

  void _showVideoPreviewDialog(BuildContext context, String videoUrl) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: FutureBuilder<VideoPlayerController>(
            future: _initializeVideoController(videoUrl),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError || !snapshot.hasData) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Error loading video',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          snapshot.error?.toString() ?? 'Unknown error',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => SafeContext.of(context).pop(),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final controller = snapshot.data!;
              return _VideoPlayerDialog(controller: controller);
            },
          ),
        );
      },
    );
  }

  Future<VideoPlayerController> _initializeVideoController(String videoUrl) async {
    final controller = VideoPlayerController.network(videoUrl);
    await controller.initialize();
    return controller;
  }
}

class _VideoPlayerDialog extends StatefulWidget {
  final VideoPlayerController controller;

  const _VideoPlayerDialog({required this.controller});

  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updatePlayingState);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updatePlayingState);
    widget.controller.dispose();
    super.dispose();
  }

  void _updatePlayingState() {
    if (mounted) {
      setState(() {
        _isPlaying = widget.controller.value.isPlaying;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.9,
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      child: AspectRatio(
        aspectRatio: widget.controller.value.aspectRatio,
        child: Card(
          color: Colors.black,
          child: Stack(
            alignment: Alignment.center,
            children: [
              VideoPlayer(widget.controller),
              if (!_isPlaying)
                Container(
                  color: Colors.black.withOpacity(0.3),
                  child: const Icon(
                    Icons.play_circle_fill,
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      if (widget.controller.value.isPlaying) {
                        widget.controller.pause();
                      } else {
                        widget.controller.play();
                      }
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white,
                  ),
                  onPressed: () => SafeContext.of(context).pop(),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: VideoProgressIndicator(
                  widget.controller,
                  allowScrubbing: true,
                  colors: VideoProgressColors(
                    playedColor: Theme.of(context).primaryColor,
                    bufferedColor: Colors.white.withOpacity(0.5),
                    backgroundColor: Colors.grey.withOpacity(0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
