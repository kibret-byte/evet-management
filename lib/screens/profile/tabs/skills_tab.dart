import 'package:flutter/material.dart';
import 'package:final_event/models/artist_profile.dart';

class SkillsTab extends StatefulWidget {
  final ArtistProfile? profile;
  final Function(bool) onValidationChanged;
  final Function(Map<String, dynamic>) onDataChanged;

  const SkillsTab({
    super.key,
    this.profile,
    required this.onValidationChanged,
    required this.onDataChanged,
  });

  @override
  State<SkillsTab> createState() => _SkillsTabState();
}

class _SkillsTabState extends State<SkillsTab> {
  final _skillController = TextEditingController();
  List<String> _skills = [];

  @override
  void initState() {
    super.initState();
    if (widget.profile != null) {
      _skills = List.from(widget.profile!.skills);
    }

    // Delay validation/data update to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _validateForm();
      _updateData();
    });
  }

  @override
  void dispose() {
    _skillController.dispose();
    super.dispose();
  }

  void _validateForm() {
    final isValid = _skills.isNotEmpty; // Optional: change logic if needed
    widget.onValidationChanged(isValid);
  }

  void _updateData() {
    widget.onDataChanged({'skills': _skills});
  }

  void _addSkill() {
    final skill = _skillController.text.trim();
    if (skill.isEmpty) return;

    if (!_skills.contains(skill)) {
      setState(() {
        _skills.add(skill);
        _skillController.clear();
      });
      _validateForm();
      _updateData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This skill is already added')),
      );
    }
  }

  void _removeSkill(String skill) {
    setState(() {
      _skills.remove(skill);
    });
    _validateForm();
    _updateData();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add your skills to help event organizers find you',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _skillController,
            decoration: const InputDecoration(
              labelText: 'Skill',
              hintText: 'e.g., Photography, Piano, Event Planning',
            ),
            onSubmitted: (_) => _addSkill(),
          ),
          const SizedBox(height: 8),

          ElevatedButton(
            onPressed: _addSkill,
            child: const Text('Add'),
          ),
          const SizedBox(height: 16),

          // Skills list
          const Text(
            'Your Skills',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (_skills.isEmpty)
            Text(
              'No skills added yet',
              style: TextStyle(
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _skills.map((skill) {
                return Chip(
                  label: Text(skill),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: () => _removeSkill(skill),
                  backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                  side: BorderSide(
                    color: Theme.of(context).primaryColor.withOpacity(0.5),
                  ),
                  labelStyle: TextStyle(
                    color: Theme.of(context).primaryColor,
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 24),

          // Skill Categories
          const Text(
            'Skill Categories',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // DJ & Audio Skills
          _buildSkillCategory(
            'DJ & Audio Skills',
            [
              'DJ',
              'Sound Mixing',
              'Audio Engineering',
              'Sound System Setup',
              'Music Selection',
              'Beat Matching',
              'Audio Equipment',
              'Live Sound',
              'Recording',
              'Audio Editing',
            ],
          ),
          
          // Vocal & Performance Skills
          _buildSkillCategory(
            'Vocal & Performance Skills',
            [
              'Singing',
              'Vocal Training',
              'Performance Art',
              'Dance',
              'Acting',
              'Public Speaking',
              'Voice Acting',
              'Choreography',
              'Stage Performance',
              'Vocal Coaching',
            ],
          ),
          
          // Music Production & Engineering
          _buildSkillCategory(
            'Music Production & Engineering',
            [
              'Music Production',
              'Studio Engineering',
              'Mixing',
              'Mastering',
              'Composition',
              'Arrangement',
              'Sound Design',
              'MIDI Programming',
              'Digital Audio Workstation',
              'Music Theory',
            ],
          ),
          
          // Instrumental Skills
          _buildSkillCategory(
            'Instrumental Skills',
            [
              'Piano',
              'Guitar',
              'Drums',
              'Bass',
              'Violin',
              'Saxophone',
              'Trumpet',
              'Flute',
              'Keyboard',
              'Percussion',
            ],
          ),
          
          // Creative & Visual Arts
          _buildSkillCategory(
            'Creative & Visual Arts',
            [
              'Photography',
              'Videography',
              'Graphic Design',
              'Digital Art',
              'Painting',
              'Sculpture',
              'Animation',
              'Video Editing',
              'Visual Effects',
              'Art Direction',
            ],
          ),
          
          // Marketing & Promotion
          _buildSkillCategory(
            'Marketing & Promotion',
            [
              'Social Media Marketing',
              'Content Creation',
              'Brand Management',
              'Event Promotion',
              'Digital Marketing',
              'Public Relations',
              'Advertising',
              'Influencer Marketing',
              'SEO',
              'Email Marketing',
            ],
          ),
          
          // Business & Professional Skills
          _buildSkillCategory(
            'Business & Professional Skills',
            [
              'Event Planning',
              'Project Management',
              'Business Development',
              'Client Relations',
              'Contract Negotiation',
              'Financial Management',
              'Team Leadership',
              'Strategic Planning',
              'Risk Management',
              'Quality Assurance',
            ],
          ),
          
          // Additional Skills
          _buildSkillCategory(
            'Additional Skills',
            [
              'Catering',
              'Decoration',
              'Lighting Design',
              'Makeup Artistry',
              'Hair Styling',
              'Bartending',
              'Security',
              'Transportation',
              'Technical Support',
              'Customer Service',
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSkillCategory(String categoryName, List<String> skills) {
    final availableSkills = skills.where((skill) => !_skills.contains(skill)).toList();
    
    if (availableSkills.isEmpty) return const SizedBox.shrink();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          categoryName,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: availableSkills.map((skill) {
            return ActionChip(
              label: Text(skill),
              onPressed: () {
                if (!_skills.contains(skill)) {
                  setState(() {
                    _skills.add(skill);
                  });
                  _validateForm();
                  _updateData();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('This skill is already added')),
                  );
                }
              },
              backgroundColor: Colors.grey[200],
              labelStyle: const TextStyle(fontSize: 12),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
