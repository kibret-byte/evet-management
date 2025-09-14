import 'package:flutter/material.dart';

class SkillsDisplay extends StatelessWidget {
  final List<String> skills;
  
  const SkillsDisplay({
    super.key,
    required this.skills,
  });
  
  @override
  Widget build(BuildContext context) {
    if (skills.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Skills',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No skills listed',
            style: TextStyle(
              color: Colors.grey[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Skills',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: skills.map((skill) => _buildSkillChip(context, skill)).toList(),
        ),
      ],
    );
  }
  
  Widget _buildSkillChip(BuildContext context, String skill) {
    return Chip(
      label: Text(skill),
      backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
      side: BorderSide(
        color: Theme.of(context).primaryColor.withOpacity(0.5),
      ),
      labelStyle: TextStyle(
        color: Theme.of(context).primaryColor,
      ),
    );
  }
}
