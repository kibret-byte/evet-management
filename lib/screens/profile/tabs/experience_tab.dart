import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/models/experience.dart';
import 'package:uuid/uuid.dart';

class ExperienceTab extends StatefulWidget {
  final ArtistProfile? profile;
  final Function(bool) onValidationChanged;
  final Function(Map<String, dynamic>) onDataChanged;

  const ExperienceTab({
    super.key,
    this.profile,
    required this.onValidationChanged,
    required this.onDataChanged,
  });

  @override
  State<ExperienceTab> createState() => _ExperienceTabState();
}

class _ExperienceTabState extends State<ExperienceTab> {
  List<Experience> _experiences = [];
  Experience? _currentExperience;
  bool _isEditing = false;

  // Form controllers
  final _titleController = TextEditingController();
  final _employerController = TextEditingController();
  final _cityController = TextEditingController();
  final _countryController = TextEditingController();

  // Form keys for validation
  final _formKey = GlobalKey<FormState>();

  // Error messages
  String? _titleError;
  String? _employerError;
  String? _dateRangeError;

  @override
  void initState() {
    super.initState();
    if (widget.profile != null) {
      _experiences = List.from(widget.profile!.experiences);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _validateForm();
      _updateData();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _employerController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  void _validateForm() {
    // Experience is optional
    widget.onValidationChanged(true);
  }

  void _updateData() {
    widget.onDataChanged({
      'experiences': _experiences.map((e) => e.toMap()).toList(),
    });
  }

  void _addExperience() {
    // Clear previous form data and errors
    _titleController.text = '';
    _employerController.text = '';
    _cityController.text = '';
    _countryController.text = '';
    _titleError = null;
    _employerError = null;
    _dateRangeError = null;

    setState(() {
      _currentExperience = Experience(
        id: const Uuid().v4(),
        title: '',
        employer: '',
        fromDate: DateTime.now().subtract(const Duration(days: 365)),
        toDate: null,
        cityName: '',
        country: '',
        employmentType: EmploymentType.fullTime,
      );
      _isEditing = true;
    });
  }

  void _editExperience(Experience experience) {
    // Set form controllers with current experience data
    _titleController.text = experience.title;
    _employerController.text = experience.employer;
    _cityController.text = experience.cityName;
    _countryController.text = experience.country;
    _titleError = null;
    _employerError = null;
    _dateRangeError = null;

    setState(() {
      _currentExperience = experience;
      _isEditing = true;
    });
  }

  void _deleteExperience(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Experience'),
        content: const Text('Are you sure you want to delete this experience?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _experiences.removeWhere((e) => e.id == id);
              });
              _updateData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  bool _validateExperienceForm() {
    bool isValid = true;

    // Validate title
    if (_titleController.text.trim().isEmpty) {
      setState(() {
        _titleError = 'Title is required';
      });
      isValid = false;
    } else {
      setState(() {
        _titleError = null;
      });
    }

    // Validate employer
    if (_employerController.text.trim().isEmpty) {
      setState(() {
        _employerError = 'Employer is required';
      });
      isValid = false;
    } else {
      setState(() {
        _employerError = null;
      });
    }

    // Validate date range (if end date is provided)
    if (_currentExperience != null && _currentExperience!.toDate != null) {
      final fromDate = _currentExperience!.fromDate;
      final toDate = _currentExperience!.toDate!;

      // Calculate difference in months
      final months = (toDate.year - fromDate.year) * 12 + toDate.month - fromDate.month;

      if (toDate.isBefore(fromDate)) {
        setState(() {
          _dateRangeError = 'End date must be after start date';
        });
        isValid = false;
      } else if (months < 1) {
        setState(() {
          _dateRangeError = 'Experience must be at least 1 month long';
        });
        isValid = false;
      } else {
        setState(() {
          _dateRangeError = null;
        });
      }
    } else {
      setState(() {
        _dateRangeError = null;
      });
    }

    return isValid;
  }

  void _saveExperience() {
    if (!_validateExperienceForm()) {
      return;
    }

    if (_currentExperience == null) return;

    final updatedExperience = Experience(
      id: _currentExperience!.id,
      title: _titleController.text.trim(),
      employer: _employerController.text.trim(),
      fromDate: _currentExperience!.fromDate,
      toDate: _currentExperience!.toDate,
      cityName: _cityController.text.trim(),
      country: _countryController.text.trim(),
      employmentType: _currentExperience!.employmentType,
    );

    setState(() {
      final index = _experiences.indexWhere((e) => e.id == updatedExperience.id);
      if (index >= 0) {
        _experiences[index] = updatedExperience;
      } else {
        _experiences.add(updatedExperience);
      }
      _isEditing = false;
      _currentExperience = null;
    });

    _updateData();
  }

  void _cancelEditing() {
    setState(() {
      _isEditing = false;
      _currentExperience = null;
      _titleError = null;
      _employerError = null;
      _dateRangeError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing) {
      return _buildExperienceForm();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add your work experience to showcase your expertise',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 16),

        // Add experience button
        Center(
          child: ElevatedButton.icon(
            onPressed: _addExperience,
            icon: const Icon(Icons.add),
            label: const Text('Add Experience'),
          ),
        ),
        const SizedBox(height: 16),

        // Experiences list
        if (_experiences.isEmpty)
          Center(
            child: Text(
              'No experience added yet',
              style: TextStyle(
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _experiences.length,
            itemBuilder: (context, index) {
              final experience = _experiences[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(
                    experience.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(experience.employer),
                      Text(
                        _formatDateRange(
                          experience.fromDate,
                          experience.toDate,
                        ),
                      ),
                      if (experience.cityName.isNotEmpty || experience.country.isNotEmpty)
                        Text(
                          [
                            if (experience.cityName.isNotEmpty) experience.cityName,
                            if (experience.country.isNotEmpty) experience.country,
                          ].join(', '),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _editExperience(experience),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _deleteExperience(experience.id),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildExperienceForm() {
    if (_currentExperience == null) return const SizedBox.shrink();

    final experience = _currentExperience!;
    final fromDate = experience.fromDate;
    final toDate = experience.toDate;
    final isCurrentJob = toDate == null;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Experience Details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          // Title
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: 'Title *',
              hintText: 'e.g., Photographer, Event Manager',
              errorText: _titleError,
            ),
          ),
          const SizedBox(height: 16),

          // Employer
          TextField(
            controller: _employerController,
            decoration: InputDecoration(
              labelText: 'Employer/Company *',
              hintText: 'e.g., ABC Events',
              errorText: _employerError,
            ),
          ),
          const SizedBox(height: 16),

          // Employment Type
          DropdownButtonFormField<EmploymentType>(
            value: experience.employmentType,
            decoration: const InputDecoration(
              labelText: 'Employment Type',
            ),
            items: EmploymentType.values.map((type) {
              return DropdownMenuItem<EmploymentType>(
                value: type,
                child: Text(_formatEmploymentType(type)),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  experience.employmentType = value;
                });
              }
            },
          ),
          const SizedBox(height: 16),

          // Date Range
          if (_dateRangeError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Text(
                _dateRangeError!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: fromDate,
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() {
                        experience.fromDate = date;
                        // Validate date range after changing
                        _validateExperienceForm();
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'From Date *',
                    ),
                    child: Text(DateFormat('MM/yyyy').format(fromDate)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: isCurrentJob
                    ? const Text('Present')
                    : InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: toDate ?? DateTime.now(),
                      firstDate: fromDate,
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() {
                        experience.toDate = date;
                        // Validate date range after changing
                        _validateExperienceForm();
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'To Date',
                    ),
                    child: Text(
                      toDate != null
                          ? DateFormat('MM/yyyy').format(toDate)
                          : 'Present',
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Current Job Checkbox
          CheckboxListTile(
            title: const Text('I currently work here'),
            value: isCurrentJob,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            onChanged: (value) {
              setState(() {
                if (value == true) {
                  experience.toDate = null;
                } else {
                  // Set end date to current date
                  experience.toDate = DateTime.now();
                  // Validate date range after changing
                  _validateExperienceForm();
                }
              });
            },
          ),
          const SizedBox(height: 16),

          // Location
          TextField(
            controller: _cityController,
            decoration: const InputDecoration(
              labelText: 'City',
              hintText: 'e.g., New York',
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _countryController,
            decoration: const InputDecoration(
              labelText: 'Country',
              hintText: 'e.g., United States',
            ),
          ),
          const SizedBox(height: 24),

          // Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _cancelEditing,
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _saveExperience,
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDateRange(DateTime fromDate, DateTime? toDate) {
    final from = DateFormat('MM/yyyy').format(fromDate);
    final to = toDate != null ? DateFormat('MM/yyyy').format(toDate) : 'Present';
    return '$from - $to';
  }

  String _formatEmploymentType(EmploymentType type) {
    switch (type) {
      case EmploymentType.fullTime:
        return 'Full-time';
      case EmploymentType.partTime:
        return 'Part-time';
      case EmploymentType.contract:
        return 'Contract';
      case EmploymentType.internship:
        return 'Internship';
      case EmploymentType.freelance:
        return 'Freelance';
      default:
        return type.toString().split('.').last;
    }
  }
}
