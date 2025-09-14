import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:final_event/constants/app_constants.dart';

class MissingIndexDialog extends StatelessWidget {
  final String indexUrl;

  const MissingIndexDialog({
    super.key,
    required this.indexUrl,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Database Index Required'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This feature requires a Firestore index that hasn\'t been created yet.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'To fix this issue:',
            ),
            const SizedBox(height: 8),
            _buildStep(
              '1',
              'Copy the URL below',
              context,
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      indexUrl,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 3,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: indexUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('URL copied to clipboard')),
                      );
                    },
                    tooltip: 'Copy URL',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _buildStep(
              '2',
              'Open the URL in a web browser',
              context,
            ),
            const SizedBox(height: 8),
            _buildStep(
              '3',
              'Sign in to your Firebase console',
              context,
            ),
            const SizedBox(height: 8),
            _buildStep(
              '4',
              'Click "Create index" to create the required index',
              context,
            ),
            const SizedBox(height: 8),
            _buildStep(
              '5',
              'Wait for the index to be built (may take a few minutes)',
              context,
            ),
            const SizedBox(height: 16),
            const Text(
              'Once the index is created, return to the app and try again.',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _buildStep(String number, String text, BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(text),
          ),
        ),
      ],
    );
  }
}
