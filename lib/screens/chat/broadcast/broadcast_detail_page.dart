import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/broadcast_summary.dart';
import '../../../services/broadcast_Service.dart';
import '../../../providers/auth_provider.dart';
import '../../../utils/safe_context.dart';


class BroadcastDetailPage extends StatelessWidget {
  final BroadcastSummary broadcast;

  const BroadcastDetailPage({super.key, required this.broadcast});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Broadcast Details'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Broadcast ${broadcast.id}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Created: ${broadcast.createdAt.toString().substring(0, 16)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Message: ${broadcast.message}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  SafeContext.of(context).pop();
                },
                child: const Text('Back to Broadcasts'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
