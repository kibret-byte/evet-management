import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_event/models/content_moderation.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/widgets/common/app_drawer.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/memory_optimizer.dart';
import 'package:final_event/utils/safe_context.dart';

class ContentDetailViewScreen extends StatefulWidget {
  final ContentReport report;
  final Map<String, dynamic> content;

  const ContentDetailViewScreen({
    Key? key,
    required this.report,
    required this.content,
  }) : super(key: key);

  @override
  State<ContentDetailViewScreen> createState() => _ContentDetailViewScreenState();
}

class _ContentDetailViewScreenState extends State<ContentDetailViewScreen>
    with MemoryOptimizedWidget<ContentDetailViewScreen> {
  final ContentModerationService _moderationService = ContentModerationService();
  String? contentOwnerName;
  bool isLoadingOwner = true;

  @override
  void initState() {
    super.initState();
    PerformanceMonitor().startOperation('content_detail_init');
    _loadContentOwner();
    PerformanceMonitor().endOperation('content_detail_init');
  }

  Future<void> _loadContentOwner() async {
    try {
      final userData = await _moderationService.getUserById(widget.report.contentOwnerId);
      if (mounted) {
        setState(() {
          contentOwnerName = userData?['displayName'] ?? 'Unknown User';
          isLoadingOwner = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          contentOwnerName = 'Unknown User';
          isLoadingOwner = false;
        });
        SafeContext.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load user information: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: Text('Content Review - ${_getContentTypeDisplayName(widget.report.contentType)}'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                isLoadingOwner = true;
              });
              _loadContentOwner();
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            isLoadingOwner = true;
          });
          await _loadContentOwner();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Report Information Card
              _buildReportInfoCard(theme),
              
              const SizedBox(height: 16),
              
              // Content Owner Information
              _buildContentOwnerCard(theme),
              
              const SizedBox(height: 16),
              
              // Reported Content Details
              _buildReportedContentCard(theme),
              
              const SizedBox(height: 16),
              
              // Report Description
              _buildReportDescriptionCard(theme),
              
              const SizedBox(height: 16),
              
              // Reporter Information
              _buildReporterInfoCard(theme),
              
              const SizedBox(height: 24),
              
              // Action Buttons (if pending)
              if (widget.report.status == ModerationStatus.pending) ...[
                _buildActionButtons(theme),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportInfoCard(ThemeData theme) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getReasonColor(widget.report.reason),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getReasonDisplayName(widget.report.reason),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: _getStatusColor(widget.report.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _getStatusDisplayName(widget.report.status),
                    style: TextStyle(
                      color: _getStatusColor(widget.report.status),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  _getContentTypeIcon(widget.report.contentType),
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  _getContentTypeDisplayName(widget.report.contentType),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Reported on: ${_formatDateTime(widget.report.reportedAt)}',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentOwnerCard(ThemeData theme) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.person,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Content Owner',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (isLoadingOwner)
              const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('Loading owner information...'),
                ],
              )
            else
              Text(
                contentOwnerName ?? 'Unknown User',
                style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'User ID: ${widget.report.contentOwnerId}',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportedContentCard(ThemeData theme) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Reported Content',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Content ID
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.link,
                    size: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Content ID: ${widget.report.reportedContentId}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Content Text
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Content:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.content['text'] ?? 
                    widget.content['message'] ?? 
                    widget.content['description'] ?? 
                    'No content available',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            
            // Additional content details
            if (widget.content['title'] != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.title,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Title: ${widget.content['title']}',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            // Show other relevant fields
            ..._buildAdditionalContentFields(),
          ],
        ),
      ),
    );
  }

  Widget _buildReportDescriptionCard(ThemeData theme) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.description,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Report Description',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.report.description,
                style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.onSurface,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReporterInfoCard(ThemeData theme) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.report,
                  size: 20,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Reporter Information',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder<String>(
              future: _getReporterDisplayName(),
              builder: (context, snapshot) {
                final reporterName = snapshot.data ?? 'Anonymous User';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reported by: $reporterName',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reporter ID: ${widget.report.reporterId}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(ThemeData theme) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _reviewReport(ModerationStatus.approved),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Approve Content'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _reviewReport(ModerationStatus.rejected),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Reject Content'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _reviewReport(ModerationStatus.removed),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.delete, size: 18),
                label: const Text('Remove Content'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _showActionDialog(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.warning, size: 18),
                label: const Text('Take Action'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildAdditionalContentFields() {
    final theme = Theme.of(context);
    final List<Widget> widgets = [];
    
    // Add other relevant fields from the content
    final fieldsToShow = ['createdAt', 'updatedAt', 'likes', 'comments', 'shares'];
    
    for (final field in fieldsToShow) {
      if (widget.content[field] != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(
                    _getFieldIcon(field),
                    size: 14,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${_getFieldDisplayName(field)}: ${_formatFieldValue(field, widget.content[field])}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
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
    
    return widgets;
  }

  IconData _getFieldIcon(String field) {
    switch (field) {
      case 'createdAt':
        return Icons.schedule;
      case 'updatedAt':
        return Icons.update;
      case 'likes':
        return Icons.favorite;
      case 'comments':
        return Icons.comment;
      case 'shares':
        return Icons.share;
      default:
        return Icons.info;
    }
  }

  String _getFieldDisplayName(String field) {
    switch (field) {
      case 'createdAt':
        return 'Created';
      case 'updatedAt':
        return 'Updated';
      case 'likes':
        return 'Likes';
      case 'comments':
        return 'Comments';
      case 'shares':
        return 'Shares';
      default:
        return field;
    }
  }

  String _formatFieldValue(String field, dynamic value) {
    if (field == 'createdAt' || field == 'updatedAt') {
      if (value is Timestamp) {
        return _formatDateTime(value.toDate());
      }
      return value.toString();
    }
    return value.toString();
  }

  Future<String> _getReporterDisplayName() async {
    try {
      final userData = await _moderationService.getUserById(widget.report.reporterId);
      return userData?['displayName'] ?? 'Anonymous User';
    } catch (e) {
      return 'Anonymous User';
    }
  }

  void _reviewReport(ModerationStatus status) {
    // Implementation would be similar to the main screen
    // For now, just show a snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Content ${status.toString().split('.').last}'),
        backgroundColor: _getStatusColor(status),
      ),
    );
  }

  void _showActionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Take Action'),
        content: const Text('Choose an action to take against the content owner:'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _takeAction('warn');
            },
            child: const Text('Warn User'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _takeAction('suspend');
            },
            child: const Text('Suspend User'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _takeAction('ban');
            },
            child: const Text('Ban User'),
          ),
        ],
      ),
    );
  }

  void _takeAction(String action) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Action taken: $action'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }

  // Helper methods (same as in main screen)
  Color _getReasonColor(ReportReason reason) {
    switch (reason) {
      case ReportReason.spam:
        return Colors.grey;
      case ReportReason.inappropriate:
        return Colors.orange;
      case ReportReason.harassment:
        return Colors.red;
      case ReportReason.violence:
        return Colors.red.shade800;
      case ReportReason.hate_speech:
        return Colors.red.shade900;
      case ReportReason.fake_news:
        return Colors.purple;
      case ReportReason.copyright:
        return Colors.blue;
      case ReportReason.other:
        return Colors.grey;
    }
  }

  String _getReasonDisplayName(ReportReason reason) {
    switch (reason) {
      case ReportReason.spam:
        return 'Spam';
      case ReportReason.inappropriate:
        return 'Inappropriate';
      case ReportReason.harassment:
        return 'Harassment';
      case ReportReason.violence:
        return 'Violence';
      case ReportReason.hate_speech:
        return 'Hate Speech';
      case ReportReason.fake_news:
        return 'Fake News';
      case ReportReason.copyright:
        return 'Copyright';
      case ReportReason.other:
        return 'Other';
    }
  }

  Color _getStatusColor(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.pending:
        return Colors.orange;
      case ModerationStatus.reviewed:
        return Colors.blue;
      case ModerationStatus.approved:
        return Colors.green;
      case ModerationStatus.rejected:
        return Colors.red;
      case ModerationStatus.removed:
        return Colors.grey;
    }
  }

  String _getStatusDisplayName(ModerationStatus status) {
    switch (status) {
      case ModerationStatus.pending:
        return 'Pending';
      case ModerationStatus.reviewed:
        return 'Reviewed';
      case ModerationStatus.approved:
        return 'Approved';
      case ModerationStatus.rejected:
        return 'Rejected';
      case ModerationStatus.removed:
        return 'Removed';
    }
  }

  IconData _getContentTypeIcon(ContentType contentType) {
    switch (contentType) {
      case ContentType.message:
        return Icons.message;
      case ContentType.broadcast:
        return Icons.broadcast_on_personal;
      case ContentType.event:
        return Icons.event;
      case ContentType.profile:
        return Icons.person;
      case ContentType.comment:
        return Icons.comment;
    }
  }

  String _getContentTypeDisplayName(ContentType contentType) {
    switch (contentType) {
      case ContentType.message:
        return 'Message';
      case ContentType.broadcast:
        return 'Broadcast';
      case ContentType.event:
        return 'Event';
      case ContentType.profile:
        return 'Profile';
      case ContentType.comment:
        return 'Comment';
    }
  }
} 