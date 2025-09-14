import 'package:flutter/material.dart';

class ProfileStats extends StatelessWidget {
  final String count;
  final String label;
  final VoidCallback? onTap;
  
  const ProfileStats({
    super.key,
    required this.count,
    required this.label,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Text(
            count,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
