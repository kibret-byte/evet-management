import 'package:flutter/material.dart';
import 'package:final_event/models/content_moderation.dart';
import 'package:final_event/services/content_moderation_service.dart';
import 'package:final_event/utils/performance_monitor.dart';
import 'package:final_event/utils/safe_context.dart';

class BlockUserDialog extends StatefulWidget {
  final String blockerId;
  final String blockedUserId;
  final String blockedUserName;

  const BlockUserDialog({
    super.key,
    required this.blockerId,
    required this.blockedUserId,
    required this.blockedUserName,
  });

  @override
  State<BlockUserDialog> createState() => _BlockUserDialogState();
}

class _BlockUserDialogState extends State<BlockUserDialog> {
  final _reasonController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _blockUser() async {
    setState(() => _isSubmitting = true);

    try {
      await ContentModerationService().blockUser(
        blockerId: widget.blockerId,
        blockedUserId: widget.blockedUserId,
        reason: _reasonController.text.trim().isNotEmpty ? _reasonController.text.trim() : null,
      );

      SafeContext.of(context).pop(true);
      SafeContext.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.blockedUserName} has been blocked.'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      SafeContext.of(context).showSnackBar(
        SnackBar(
          content: Text('Error blocking user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Block User',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Are you sure you want to block ${widget.blockedUserName}?',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Blocked users cannot:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '• Send you messages\n• See your profile\n• Interact with your content',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          
          TextField(
            controller: _reasonController,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Reason for blocking (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          
          const SizedBox(height: 16),
          
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.warning_amber_outlined,
                  color: Colors.orange,
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You can unblock this user later from your settings.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _blockUser,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
          ),
          child: _isSubmitting
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('Block User'),
        ),
      ],
    );
  }
} 