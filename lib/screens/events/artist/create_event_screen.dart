import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:async';
import 'package:final_event/config/theme.dart';
import 'package:final_event/models/event.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../constants/app_constants.dart';
import '../../../providers/enhanced_event_provider.dart';
import '../../../utils/safe_context.dart';
import '../../../utils/print_cleanup.dart';

class ProgramItem {
  DateTime date;
  TimeOfDay time;
  String title;
  ProgramItem({required this.date, required this.time, required this.title});
}

class CreateEventArtistScreen extends StatefulWidget {
  final Event? event;
  const CreateEventArtistScreen({super.key, this.event});

  @override
  State<CreateEventArtistScreen> createState() => _CreateEventArtistScreenState();
}

class _CreateEventArtistScreenState extends State<CreateEventArtistScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _startTime = TimeOfDay.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 1, hours: 2));
  TimeOfDay _endTime = TimeOfDay.now().replacing(
    hour: (TimeOfDay.now().hour + 2) % 24,
  );

  String _selectedCategory = 'Private Celebrations';
  final List<String> _categories = AppConstants.eventCategories;

  final List<String> _allSkills = [
    'Singing', 'Dancing', 'Photography', 'Design', 'Programming', 'Marketing',
    'Writing', 'Acting', 'Cooking', 'Teaching', 'Public Speaking', 'Videography'
  ];
  final List<String> _selectedSkills = [];

  File? _imageFile;
  bool _isUsingCurrentLocation = false;
  bool _isLoading = false;
  bool _isUploading = false;
  bool _uploadError = false;
  double _uploadProgress = 0.0;
  String? _uploadedImageUrl;
  UploadTask? _uploadTask;

  // New fields
  final TextEditingController _organizerController = TextEditingController();

  final _maxAttendeesController = TextEditingController();
  final _ticketPriceController = TextEditingController();
  final _contactController = TextEditingController();
  final _websiteController = TextEditingController();
  final _minAgeController = TextEditingController();
  final _maxAgeController = TextEditingController();
  DateTime? _registrationDeadline;
  bool _isFree = true;
  String _eventType = 'In-person';
  final List<String> _eventTypes = ['In-person', 'Online', 'Hybrid'];
  final List<String> _allTags = [
    'Networking', 'Workshop', 'Family Friendly', 'Music', 'Art', 'Tech', 'Business', 'Education', 'Sports', 'Food', 'Charity', 'Festival', 'Party', 'Seminar', 'Meetup'
  ];
  final List<String> _selectedTags = [];

  final List<ProgramItem> _programs = [];

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      // Pre-fill form fields for editing
      _titleController.text = widget.event!.title;
      _descriptionController.text = widget.event!.description;
      _locationController.text = widget.event!.location;
      _startDate = widget.event!.startDate;
      _endDate = widget.event!.endDate;
      _startTime = TimeOfDay(hour: widget.event!.startDate.hour, minute: widget.event!.startDate.minute);
      _endTime = TimeOfDay(hour: widget.event!.endDate.hour, minute: widget.event!.endDate.minute);
      _selectedCategory = widget.event!.category;
      _selectedSkills.clear();
      _selectedSkills.addAll(widget.event!.skills);
      _uploadedImageUrl = widget.event!.imageUrl;

      // Pre-fill new event details fields
      _maxAttendeesController.text = widget.event!.maxAttendees?.toString() ?? '';
      _ticketPriceController.text = widget.event!.ticketPrice?.toString() ?? '';
      _contactController.text = widget.event!.contactInfo ?? '';
      _websiteController.text = widget.event!.organizerWebsite ?? '';
      _minAgeController.text = widget.event!.minAge?.toString() ?? '';
      _maxAgeController.text = widget.event!.maxAge?.toString() ?? '';
      _registrationDeadline = widget.event!.registrationDeadline;
      _isFree = widget.event!.isFree ?? true;
      _eventType = widget.event!.eventType ?? 'In-person';

      // Pre-fill tags
      _selectedTags.clear();
      if (widget.event!.tags != null) {
        _selectedTags.addAll(widget.event!.tags!);
      }

      // Pre-fill programs
      _programs.clear();
      if (widget.event!.programs != null) {
        for (final p in widget.event!.programs!) {
          _programs.add(ProgramItem(
            date: p['date'] != null ? _parseDateTime(p['date']) ?? widget.event!.startDate : widget.event!.startDate,
            time: TimeOfDay(hour: p['hour'] ?? 0, minute: p['minute'] ?? 0),
            title: p['title'] ?? '',
          ));
        }
      }

      // Debug log to verify data loading
      PrintCleanup.logEvent('Editing', widget.event!.id, widget.event!.title);
      PrintCleanup.log('Max attendees: ${widget.event!.maxAttendees}');
      PrintCleanup.log('Ticket price: ${widget.event!.ticketPrice}');
      PrintCleanup.log('Contact info: ${widget.event!.contactInfo}');
      PrintCleanup.log('Website: ${widget.event!.organizerWebsite}');
      PrintCleanup.log('Min age: ${widget.event!.minAge}');
      PrintCleanup.log('Max age: ${widget.event!.maxAge}');
      PrintCleanup.log('Registration deadline: ${widget.event!.registrationDeadline}');
      PrintCleanup.log('Is free: ${widget.event!.isFree}');
      PrintCleanup.log('Event type: ${widget.event!.eventType}');
      PrintCleanup.log('Tags: ${widget.event!.tags}');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _maxAttendeesController.dispose();
    _ticketPriceController.dispose();
    _contactController.dispose();
    _websiteController.dispose();
    _minAgeController.dispose();
    _maxAgeController.dispose();
    _uploadTask?.cancel();
    _organizerController.dispose();
    super.dispose();
  }

  /// Safely parse DateTime from various formats
  DateTime? _parseDateTime(dynamic date) {
    if (date == null) return null;
    if (date is DateTime) return date;
    if (date is String) {
      try {
        return DateTime.parse(date);
      } catch (e) {
        debugPrint('Error parsing date: $date - $e');
        return null;
      }
    }
    return null;
  }

  /// Get today's date without time component
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Show date picker with past date prevention
  Future<DateTime?> _showDatePicker({
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) async {
    return await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(_today) ? _today : initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }

  Future<void> _selectStartDate() async {
    final pickedDate = await _showDatePicker(
      initialDate: _startDate,
      firstDate: _today,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null && pickedDate != _startDate) {
      setState(() {
        _startDate = pickedDate;
        // If end date is before start date, update it
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      });
    }
  }

  Future<void> _selectStartTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );

    if (pickedTime != null && pickedTime != _startTime) {
      setState(() {
        _startTime = pickedTime;
      });
    }
  }

  Future<void> _selectEndDate() async {
    final minDate = _startDate.isAfter(_today) ? _startDate : _today;
    
    final pickedDate = await _showDatePicker(
      initialDate: _endDate.isBefore(minDate) ? minDate : _endDate,
      firstDate: minDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null && pickedDate != _endDate) {
      setState(() {
        _endDate = pickedDate;
      });
    }
  }

  Future<void> _selectEndTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );

    if (pickedTime != null && pickedTime != _endTime) {
      setState(() {
        _endTime = pickedTime;
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
        // Reset upload states when a new image is selected
        _uploadError = false;
        _uploadedImageUrl = null;
      });

      // Automatically start uploading the image
      _uploadImage();
    }
  }

  Future<void> _uploadImage() async {
    if (_imageFile == null) return;

    final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
    final userId = authProvider.user?.uid;

    if (userId == null) {
      SafeContext.safeShowSnackBar(context, 'You must be logged in to upload images');
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
      _uploadError = false;
    });

    try {
      // Create a unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = 'event_images/${userId}_$timestamp.jpg';

      // Get a reference to the storage location
      final storageRef = FirebaseStorage.instance.ref().child(filename);

      // Start the upload task
      _uploadTask = storageRef.putFile(_imageFile!);

      // Listen for state changes, errors, and completion events
      _uploadTask!.snapshotEvents.listen((TaskSnapshot snapshot) {
        setState(() {
          _uploadProgress = snapshot.bytesTransferred / snapshot.totalBytes;
        });
      }, onError: (e) {
        setState(() {
          _isUploading = false;
          _uploadError = true;
        });
      });

      // Wait for the upload to complete
      await _uploadTask!.whenComplete(() {});

      // Get the download URL
      final downloadUrl = await storageRef.getDownloadURL();

      setState(() {
        _uploadedImageUrl = downloadUrl;
        _isUploading = false;
      });
    } catch (e) {
      setState(() {
        _isUploading = false;
        _uploadError = true;
      });
      SafeContext.safeShowSnackBar(context, 'Error uploading image: $e');
    }
  }

  void _removeImage() {
    setState(() {
      _imageFile = null;
      _uploadedImageUrl = null;
      _uploadError = false;
    });
  }

  void _retryUpload() {
    _uploadImage();
  }

  /// Validate event dates and registration deadline
  void _validateEventDates(DateTime startDateTime, DateTime endDateTime) {
    final startDateOnly = DateTime(startDateTime.year, startDateTime.month, startDateTime.day);
    
    // Validate that start date is not in the past
    if (startDateOnly.isBefore(_today)) {
      throw Exception('Event start date cannot be in the past');
    }
    
    // Validate that end time is after start time
    if (endDateTime.isBefore(startDateTime)) {
      throw Exception('End time must be after start time');
    }
    
    // Validate registration deadline if set
    if (_registrationDeadline != null) {
      final registrationDateOnly = DateTime(
        _registrationDeadline!.year, 
        _registrationDeadline!.month, 
        _registrationDeadline!.day
      );
      
      if (registrationDateOnly.isBefore(_today)) {
        throw Exception('Registration deadline cannot be in the past');
      }
      
      if (registrationDateOnly.isAfter(startDateOnly)) {
        throw Exception('Registration deadline cannot be after the event start date');
      }
    }
  }

  Future<String> _getOrganizerNameFromFirestore(String uid) async {
    try {
      debugPrint('Fetching organizer name for UID: $uid');

      final doc = await FirebaseFirestore.instance
          .collection(AppConstants.artistProfilesCollection)
          .doc(uid)
          .get();

      debugPrint('Document fetched: ${doc.exists}');

      final data = doc.data();
      if (data != null) {
        final firstName = (data['firstName'] ?? '').toString().trim();
        final lastName = (data['lastName'] ?? '').toString().trim();
        final fullName = (firstName + ' ' + lastName).trim();

        debugPrint('Parsed full name: "$fullName"');

        if (fullName.isNotEmpty) return fullName;
      } else {
        debugPrint('No data found in document');
      }
    } catch (e, stack) {
      debugPrint('Error fetching organizer name: $e');
      debugPrint('Stack trace: $stack');
    }

    return 'Anonymous';
  }



  Future<void> _createEvent() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSkills.isEmpty) {
      SafeContext.safeShowSnackBar(context, 'Please select at least one skill');
      return;
    }
    if (_isUploading) {
      SafeContext.safeShowSnackBar(context, 'Please wait for the image to finish uploading');
      return;
    }
    setState(() {
      _isLoading = true;
    });
    try {
      final authProvider = Provider.of<AuthProviderAuth>(context, listen: false);
      final eventProvider = Provider.of<EnhancedEventProvider>(context, listen: false);
      final user = authProvider.user;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Always get organizer name from artistProfiles, default to Anonymous
      final organizerName = await _getOrganizerNameFromFirestore(user.uid);

      // Combine date and time
      final startDateTime = DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day,
        _startTime.hour,
        _startTime.minute,
      );

      final endDateTime = DateTime(
        _endDate.year,
        _endDate.month,
        _endDate.day,
        _endTime.hour,
        _endTime.minute,
      );

      // Validate event dates
      _validateEventDates(startDateTime, endDateTime);

      // Prepare programs for Firestore
      final programsForFirestore = _programs.map((p) => {
        'date': p.date.toIso8601String(),
        'hour': p.time.hour,
        'minute': p.time.minute,
        'title': p.title,
      }).toList();

      if (widget.event != null) {
        // Edit mode: update the event
        await eventProvider.updateEvent(
          eventId: widget.event!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          startDate: startDateTime,
          endDate: endDateTime,
          location: _locationController.text.trim(),
          skills: _selectedSkills,
          category: _selectedCategory,
          imageUrl: _uploadedImageUrl,
          programs: programsForFirestore,
          maxAttendees: int.tryParse(_maxAttendeesController.text) ?? 0,
          ticketPrice: double.tryParse(_ticketPriceController.text) ?? 0.0,
          contactInfo: _contactController.text.trim(),
          organizerWebsite: _websiteController.text.trim(),
          minAge: int.tryParse(_minAgeController.text) ?? 0,
          maxAge: int.tryParse(_maxAgeController.text) ?? 0,
          registrationDeadline: _registrationDeadline,
          isFree: _isFree,
          eventType: _eventType,
          tags: _selectedTags,
        );
        if (mounted) {
          SafeContext.safeShowSnackBar(context, 'Event updated successfully');
          SafeContext.safePop(context);
        }
      } else {
        // Create event with the uploaded image URL
        await eventProvider.createEvent(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          organizerId: user.uid,
          organizerName: organizerName,
          startDate: startDateTime,
          endDate: endDateTime,
          location: _locationController.text.trim(),
          skills: _selectedSkills,
          category: _selectedCategory,
          imageUrl: _uploadedImageUrl,
          programs: programsForFirestore,
          maxAttendees: int.tryParse(_maxAttendeesController.text) ?? 0,
          ticketPrice: double.tryParse(_ticketPriceController.text) ?? 0.0,
          contactInfo: _contactController.text.trim(),
          organizerWebsite: _websiteController.text.trim(),
          minAge: int.tryParse(_minAgeController.text) ?? 0,
          maxAge: int.tryParse(_maxAgeController.text) ?? 0,
          registrationDeadline: _registrationDeadline,
          isFree: _isFree,
          eventType: _eventType,
          tags: _selectedTags,
        );
        if (mounted) {
          SafeContext.safeShowSnackBar(context, 'Event created successfully');
          Navigator.pop(context, true); // Return true to indicate success
        }
      }
    } catch (e) {
      if (mounted) {
        SafeContext.safeShowSnackBar(context, 'Error creating event: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('MMM d, yyyy');

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.event != null ? 'Edit Event' : 'Create Event'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image picker with overlay controls
                    Text('Event Image', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    GestureDetector(
                      onTap: _isUploading ? null : (_imageFile == null ? _pickImage : null),
                      child: Container(
                        height: 180,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.primaryColor.withOpacity(0.3),
                            width: 2,
                            style: BorderStyle.solid,
                          ),
                          color: Colors.white,
                        ),
                        child: Stack(
                          children: [
                            // Image display
                            if (_imageFile != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.file(
                                  _imageFile!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                              )
                            else if (_uploadedImageUrl != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  _uploadedImageUrl!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                ),
                              )
                            else
                              Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate, size: 48, color: AppTheme.primaryColor),
                                    const SizedBox(height: 8),
                                    Text('Add Event Image', style: AppTheme.bodyStyle),
                                  ],
                                ),
                              ),
                            // Upload progress indicator overlay
                            if (_isUploading)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(
                                      value: _uploadProgress,
                                      color: Colors.white,
                                      strokeWidth: 4,
                                    ),
                                    const SizedBox(height: 12),
                                    Text('${(_uploadProgress * 100).toInt()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                              ),
                            // Upload error overlay with retry button
                            if (_uploadError && _imageFile != null)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.error_outline, color: Colors.red, size: 40),
                                    const SizedBox(height: 8),
                                    const Text('Upload failed', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 12),
                                    ElevatedButton.icon(
                                      onPressed: _retryUpload,
                                      icon: const Icon(Icons.refresh),
                                      label: const Text('Retry'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            // Edit/Delete controls overlay when image is selected, uploaded successfully, and not uploading
                            if ((_imageFile != null || _uploadedImageUrl != null) && !_isUploading && !_uploadError)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: Colors.black.withOpacity(0.6),
                                      radius: 18,
                                      child: IconButton(
                                        icon: const Icon(Icons.edit, size: 18, color: Colors.white),
                                        onPressed: _pickImage,
                                        tooltip: 'Change image',
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    CircleAvatar(
                                      backgroundColor: Colors.black.withOpacity(0.6),
                                      radius: 18,
                                      child: IconButton(
                                        icon: const Icon(Icons.delete, size: 18, color: Colors.white),
                                        onPressed: _removeImage,
                                        tooltip: 'Remove image',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Section: Basic Info
                    Text('Basic Information', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    TextFormField(
                      controller: _titleController,
                      decoration: AppTheme.inputDecoration(
                        labelText: 'Event Title',
                        hintText: 'Enter event title',
                        prefixIcon: const Icon(Icons.title, color: Color(0xFF1A237E)),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter an event title';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // Read-only Organizer field
                    Builder(
                      builder: (context) {
                        final user = Provider.of<AuthProviderAuth>(context, listen: false).user;
                        final uid = user?.uid;
                        if (uid == null || uid.isEmpty) {
                          return TextFormField(
                            initialValue: 'No user ID',
                            decoration: AppTheme.inputDecoration(
                              labelText: 'Organizer',
                              prefixIcon: const Icon(Icons.person, color: Color(0xFF1A237E)),
                            ),
                            enabled: false,
                            style: const TextStyle(color: Colors.red),
                          );
                        }
                        return FutureBuilder<String?>(
                          future: _getOrganizerNameFromFirestore(uid),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return TextFormField(
                                controller: TextEditingController(text: 'Loading...'),
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Organizer',
                                  prefixIcon: const Icon(Icons.person, color: Color(0xFF1A237E)),
                                ),
                                enabled: false,
                              );
                            }

                            if (snapshot.hasError) {
                              return TextFormField(
                                controller: TextEditingController(text: 'Error loading name'),
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Organizer',
                                  prefixIcon: const Icon(Icons.person, color: Color(0xFF1A237E)),
                                ),
                                enabled: false,
                                style: const TextStyle(color: Colors.red),
                              );
                            }

                            final name = snapshot.data ?? 'No name set (update your profile)';
                            _organizerController.text = name;

                            return TextFormField(
                              controller: _organizerController,
                              decoration: AppTheme.inputDecoration(
                                labelText: 'Organizer',
                                prefixIcon: const Icon(Icons.person, color: Color(0xFF1A237E)),
                              ),
                              enabled: false,
                              style: TextStyle(color: name == 'No name set (update your profile)' ? Colors.red : null),
                            );
                          },
                        );

                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: AppTheme.inputDecoration(
                        labelText: 'Description',
                        hintText: 'Enter event description',
                        prefixIcon: const Icon(Icons.description, color: Color(0xFF1A237E)),
                      ).copyWith(alignLabelWithHint: true),
                      maxLines: 5,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter an event description';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: AppTheme.inputDecoration(
                        labelText: 'Category',
                        prefixIcon: const Icon(Icons.category, color: Color(0xFF1A237E)),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(
                            category,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 14),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        }
                      },
                      isExpanded: true,
                      menuMaxHeight: 300,
                      dropdownColor: Colors.white,
                    ),
                    const SizedBox(height: 28),
                    // Section: Skills
                    Text('Performances', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _allSkills.map((skill) {
                        final isSelected = _selectedSkills.contains(skill);
                        return ChoiceChip(
                          label: Text(skill),
                          selected: isSelected,
                          selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                          labelStyle: TextStyle(
                            color: isSelected ? AppTheme.primaryColor : AppTheme.textColor,
                            fontWeight: FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: isSelected ? AppTheme.primaryColor : AppTheme.textColor, width: 1.5),
                          ),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedSkills.add(skill);
                              } else {
                                _selectedSkills.remove(skill);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),
                    // Section: Date & Time
                    Text('Date & Time', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _selectStartDate,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: AppTheme.inputDecoration(
                                labelText: 'Start Date',
                                prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF1A237E)),
                              ),
                              child: Text(dateFormat.format(_startDate)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: InkWell(
                            onTap: _selectStartTime,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: AppTheme.inputDecoration(
                                labelText: 'Start Time',
                                prefixIcon: const Icon(Icons.access_time, color: Color(0xFF1A237E)),
                              ),
                              child: Text(_startTime.format(context)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _selectEndDate,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: AppTheme.inputDecoration(
                                labelText: 'End Date',
                                prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF1A237E)),
                              ),
                              child: Text(dateFormat.format(_endDate)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: InkWell(
                            onTap: _selectEndTime,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: AppTheme.inputDecoration(
                                labelText: 'End Time',
                                prefixIcon: const Icon(Icons.access_time, color: Color(0xFF1A237E)),
                              ),
                              child: Text(_endTime.format(context)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    // Section: Location
                    Text('Location', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    TextFormField(
                      controller: _locationController,
                      decoration: AppTheme.inputDecoration(
                        labelText: 'Location',
                        hintText: 'Enter event location',
                        prefixIcon: const Icon(Icons.location_on, color: Color(0xFF1A237E)),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a location';
                        }
                        return null;
                      },
                      enabled: !_isUsingCurrentLocation,
                    ),
                    const SizedBox(height: 36),
                    // Section: Event Details
                    Text('Event Details', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isNarrow = constraints.maxWidth < 400;
                        if (isNarrow) {
                          // Stack vertically on small screens
                          return Column(
                            children: [
                              TextFormField(
                                controller: _maxAttendeesController,
                                keyboardType: TextInputType.number,
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Max Attendees',
                                  hintText: 'e.g. 100',
                                  prefixIcon: const Icon(Icons.people, color: Color(0xFF1A237E)),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _ticketPriceController,
                                keyboardType: TextInputType.numberWithOptions(decimal: true),
                                enabled: !_isFree,
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Ticket Price',
                                  hintText: 'e.g. 20',
                                  prefixIcon: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    child: const Text(
                                      '€',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1A237E),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        } else {
                          // Row for wide screens
                          return Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _maxAttendeesController,
                                  keyboardType: TextInputType.number,
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Max Attendees',
                                    hintText: 'e.g. 100',
                                    prefixIcon: const Icon(Icons.people, color: Color(0xFF1A237E)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextFormField(
                                  controller: _ticketPriceController,
                                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                                  enabled: !_isFree,
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Ticket Price',
                                    hintText: 'e.g. 20',
                                    prefixIcon: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      child: const Text(
                                        '€',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1A237E),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    // Move the Free switch below the price field
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Switch(
                            value: _isFree,
                            onChanged: (val) {
                              setState(() => _isFree = val);
                            },
                            activeColor: AppTheme.accentColor,
                          ),
                          Text('Free', style: TextStyle(fontSize: 14, color: AppTheme.primaryColor, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Contact Info & Event Type (responsive)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isNarrow = constraints.maxWidth < 400;
                        if (isNarrow) {
                          return Column(
                            children: [
                              TextFormField(
                                controller: _contactController,
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Contact Info',
                                  hintText: 'Email or phone',
                                  prefixIcon: const Icon(Icons.contact_mail, color: Color(0xFF1A237E)),
                                ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: _eventType,
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Event Type',
                                  prefixIcon: const Icon(Icons.event_available, color: Color(0xFF1A237E)),
                                ),
                                items: _eventTypes.map((type) => DropdownMenuItem(
                                  value: type, 
                                  child: Text(
                                    type,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                )).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _eventType = val);
                                },
                                isExpanded: true,
                                menuMaxHeight: 200,
                                dropdownColor: Colors.white,
                              ),
                            ],
                          );
                        } else {
                          return Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _contactController,
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Contact Info',
                                    hintText: 'Email or phone',
                                    prefixIcon: const Icon(Icons.contact_mail, color: Color(0xFF1A237E)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _eventType,
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Event Type',
                                    prefixIcon: const Icon(Icons.event_available, color: Color(0xFF1A237E)),
                                  ),
                                  items: _eventTypes.map((type) => DropdownMenuItem(
                                    value: type, 
                                    child: Text(
                                      type,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  )).toList(),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _eventType = val);
                                  },
                                  isExpanded: true,
                                  menuMaxHeight: 200,
                                  dropdownColor: Colors.white,
                                ),
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    // Registration Deadline & Organizer Website (responsive)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isNarrow = constraints.maxWidth < 400;
                        if (isNarrow) {
                          return Column(
                            children: [
                              InkWell(
                                onTap: () async {
                                  final picked = await _showDatePicker(
                                    initialDate: _registrationDeadline ?? _today,
                                    firstDate: _today,
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (picked != null) {
                                    setState(() => _registrationDeadline = picked);
                                  }
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: InputDecorator(
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Registration Deadline',
                                    prefixIcon: const Icon(Icons.event_busy, color: Color(0xFF1A237E)),
                                  ),
                                  child: Text(_registrationDeadline != null ? dateFormat.format(_registrationDeadline!) : 'Select date'),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _websiteController,
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Organizer Website',
                                  hintText: 'https://example.com',
                                  prefixIcon: const Icon(Icons.link, color: Color(0xFF1A237E)),
                                ),
                              ),
                            ],
                          );
                        } else {
                          return Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await _showDatePicker(
                                      initialDate: _registrationDeadline ?? _today,
                                      firstDate: _today,
                                      lastDate: DateTime.now().add(const Duration(days: 365)),
                                    );
                                    if (picked != null) {
                                      setState(() => _registrationDeadline = picked);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: InputDecorator(
                                    decoration: AppTheme.inputDecoration(
                                      labelText: 'Registration Deadline',
                                      prefixIcon: const Icon(Icons.event_busy, color: Color(0xFF1A237E)),
                                    ),
                                    child: Text(_registrationDeadline != null ? dateFormat.format(_registrationDeadline!) : 'Select date'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextFormField(
                                  controller: _websiteController,
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Organizer Website',
                                    hintText: 'https://example.com',
                                    prefixIcon: const Icon(Icons.link, color: Color(0xFF1A237E)),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    // Min Age & Max Age (responsive)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isNarrow = constraints.maxWidth < 400;
                        if (isNarrow) {
                          return Column(
                            children: [
                              TextFormField(
                                controller: _minAgeController,
                                keyboardType: TextInputType.number,
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Min Age',
                                  hintText: 'e.g. 18',
                                  prefixIcon: const Icon(Icons.cake, color: Color(0xFF1A237E)),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _maxAgeController,
                                keyboardType: TextInputType.number,
                                decoration: AppTheme.inputDecoration(
                                  labelText: 'Max Age',
                                  hintText: 'e.g. 60',
                                  prefixIcon: const Icon(Icons.cake_outlined, color: Color(0xFF1A237E)),
                                ),
                              ),
                            ],
                          );
                        } else {
                          return Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _minAgeController,
                                  keyboardType: TextInputType.number,
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Min Age',
                                    hintText: 'e.g. 18',
                                    prefixIcon: const Icon(Icons.cake, color: Color(0xFF1A237E)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: TextFormField(
                                  controller: _maxAgeController,
                                  keyboardType: TextInputType.number,
                                  decoration: AppTheme.inputDecoration(
                                    labelText: 'Max Age',
                                    hintText: 'e.g. 60',
                                    prefixIcon: const Icon(Icons.cake_outlined, color: Color(0xFF1A237E)),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 28),
                    // Section: Tags
                    Text('Event Tags', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _allTags.map((tag) {
                        final isSelected = _selectedTags.contains(tag);
                        return ChoiceChip(
                          label: Text(tag),
                          selected: isSelected,
                          selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                          labelStyle: TextStyle(
                            color: isSelected ? AppTheme.primaryColor : AppTheme.textColor,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedTags.add(tag);
                              } else {
                                _selectedTags.remove(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),
                    // Section: Event Program
                    Text('Event Program', style: AppTheme.subtitleStyle),
                    const Divider(height: 24, thickness: 1.2),
                    if (_programs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text('No program items added yet.', style: AppTheme.bodyStyle.copyWith(color: Colors.grey)),
                      ),
                    ..._programs.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final item = entry.value;
                      return Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                            child: Text(item.date.toString().split(' ')[0], style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 13)),
                          ),
                          title: Text(item.title, style: AppTheme.bodyStyle.copyWith(fontWeight: FontWeight.w600)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit, color: AppTheme.primaryColor),
                                tooltip: 'Edit',
                                onPressed: () async {
                                  final minDate = widget.event?.startDate ?? _today;
                                  
                                  final pickedDate = await _showDatePicker(
                                    initialDate: item.date.isBefore(_today) ? _today : item.date,
                                    firstDate: minDate,
                                    lastDate: widget.event?.endDate ?? DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (pickedDate == null) return;
                                  final pickedTime = await showTimePicker(context: context, initialTime: item.time);
                                  if (pickedTime == null) return;
                                  final controller = TextEditingController(text: item.title);
                                  String? result = await showDialog<String>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text('Edit Program Title'),
                                      content: TextField(
                                        controller: controller,
                                        autofocus: true,
                                        decoration: InputDecoration(hintText: 'Enter program item title'),
                                      ),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
                                        ElevatedButton(
                                          onPressed: () {
                                            if (controller.text.trim().isEmpty) return;
                                            Navigator.pop(ctx, controller.text.trim());
                                          },
                                          child: Text('Save'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (result == null || result.trim().isEmpty) return;
                                  setState(() => _programs[idx] = ProgramItem(date: pickedDate, time: pickedTime, title: result.trim()));
                                },
                              ),
                              IconButton(
                                icon: Icon(Icons.delete, color: Colors.red),
                                tooltip: 'Delete',
                                onPressed: () => setState(() => _programs.removeAt(idx)),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: Icon(Icons.add),
                          label: Text('Add Program Item'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          onPressed: () async {
                            final minDate = widget.event?.startDate ?? _today;
                            
                            final pickedDate = await _showDatePicker(
                              initialDate: minDate,
                              firstDate: minDate,
                              lastDate: widget.event?.endDate ?? DateTime.now().add(const Duration(days: 365)),
                            );
                            if (pickedDate == null) return;
                            final pickedTime = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                            if (pickedTime == null) return;
                            final controller = TextEditingController();
                            String? result = await showDialog<String>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text('Program Title'),
                                content: TextField(
                                  controller: controller,
                                  autofocus: true,
                                  decoration: InputDecoration(hintText: 'Enter program item title'),
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel')),
                                  ElevatedButton(
                                    onPressed: () {
                                      if (controller.text.trim().isEmpty) return;
                                      Navigator.pop(ctx, controller.text.trim());
                                    },
                                    child: Text('Add'),
                                  ),
                                ],
                              ),
                            );
                            if (result == null || result.trim().isEmpty) return;
                            setState(() => _programs.add(ProgramItem(date: pickedDate, time: pickedTime, title: result.trim())));
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    // Create/Save button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _createEvent,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          elevation: 8,
                          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                            : Text(widget.event != null ? 'Save Changes' : 'Create Event'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
