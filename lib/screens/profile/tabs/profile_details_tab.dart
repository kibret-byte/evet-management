import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:final_event/models/artist_profile.dart';
import 'package:final_event/utils/phone_validation_helper.dart';

class ProfileDetailsTab extends StatefulWidget {
  final ArtistProfile? profile;
  final Function(bool) onValidationChanged;
  final Function(Map<String, dynamic>) onDataChanged;

  const ProfileDetailsTab({
    super.key,
    this.profile,
    required this.onValidationChanged,
    required this.onDataChanged,
  });

  @override
  State<ProfileDetailsTab> createState() => _ProfileDetailsTabState();
}

class _ProfileDetailsTabState extends State<ProfileDetailsTab> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _regionController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipCodeController = TextEditingController();
  DateTime? _birthDate;
  String _selectedCountryCode = 'IT';
  String _phoneNumber = '';

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _validateForm();

      });
    });

  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _regionController.dispose();
    _stateController.dispose();
    _zipCodeController.dispose();
    super.dispose();
  }

  void _initializeControllers() {
    if (widget.profile != null) {
      _firstNameController.text = widget.profile!.firstName;
      _lastNameController.text = widget.profile!.lastName;
      _emailController.text = widget.profile!.email;
      
      // Initialize phone number
      if (widget.profile!.phoneNumber != null && widget.profile!.phoneNumber!.isNotEmpty) {
        String phoneNumber = widget.profile!.phoneNumber!;
        if (phoneNumber.startsWith('+')) {
          // Extract the phone number part (remove country code)
          String countryCode = _getInitialCountryCode();
          String dialCode = _getCountryDialCode(countryCode);
          if (phoneNumber.startsWith('+$dialCode')) {
            String phonePart = phoneNumber.substring(dialCode.length + 1);
            _phoneController.text = phonePart;
            _phoneNumber = phoneNumber;
          } else {
            _phoneController.text = phoneNumber.substring(1);
            _phoneNumber = phoneNumber;
          }
        } else {
          _phoneController.text = widget.profile!.phoneNumber!;
          _phoneNumber = '+${_getCountryDialCode(_selectedCountryCode)}${widget.profile!.phoneNumber!}';
        }
      }
      
      _address1Controller.text = widget.profile!.address1 ?? '';
      _address2Controller.text = widget.profile!.address2 ?? '';
      _cityController.text = widget.profile!.cityName ?? '';
      _regionController.text = widget.profile!.region ?? '';
      _stateController.text = widget.profile!.state ?? '';
      _zipCodeController.text = widget.profile!.zipCode ?? '';
      _birthDate = widget.profile!.birthDate;
    }

    // Add listeners to all controllers
    _firstNameController.addListener(_onFormChanged);
    _lastNameController.addListener(_onFormChanged);
    _emailController.addListener(_onFormChanged);
    _phoneController.addListener(_onFormChanged);
    _address1Controller.addListener(_onFormChanged);
    _address2Controller.addListener(_onFormChanged);
    _cityController.addListener(_onFormChanged);
    _regionController.addListener(_onFormChanged);
    _stateController.addListener(_onFormChanged);
    _zipCodeController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    _validateForm();
    _updateData();
  }

  String _getInitialCountryCode() {
    if (widget.profile?.phoneNumber != null && widget.profile!.phoneNumber!.isNotEmpty) {
      // Try to parse the existing phone number
      String phoneNumber = widget.profile!.phoneNumber!;
      if (phoneNumber.startsWith('+')) {
        // Extract country code and number
        String number = phoneNumber.substring(1);
        
        // Find the country code (first 1-3 digits)
        for (int i = 1; i <= 3; i++) {
          if (number.length >= i) {
            String potentialCode = number.substring(0, i);
            // You can add more country code mappings here
            if (potentialCode == '39') {
              return 'IT';
            } else if (potentialCode == '41') {
              return 'CH';
            } else if (potentialCode == '1') {
              return 'US';
            } else if (potentialCode == '44') {
              return 'GB';
            } else if (potentialCode == '91') {
              return 'IN';
            } else if (potentialCode == '86') {
              return 'CN';
            } else if (potentialCode == '81') {
              return 'JP';
            } else if (potentialCode == '49') {
              return 'DE';
            } else if (potentialCode == '33') {
              return 'FR';
            } else if (potentialCode == '34') {
              return 'ES';
            } else if (potentialCode == '7') {
              return 'RU';
            } else if (potentialCode == '40') {
              return 'RO';
            } else if (potentialCode == '351') {
              return 'PT';
            } else if (potentialCode == '61') {
              return 'AU';
            } else if (potentialCode == '55') {
              return 'BR';
            } else if (potentialCode == '52') {
              return 'MX';
            } else if (potentialCode == '82') {
              return 'KR';
            } else if (potentialCode == '66') {
              return 'TH';
            } else if (potentialCode == '84') {
              return 'VN';
            } else if (potentialCode == '63') {
              return 'PH';
            } else if (potentialCode == '60') {
              return 'MY';
            } else if (potentialCode == '65') {
              return 'SG';
            } else if (potentialCode == '852') {
              return 'HK';
            } else if (potentialCode == '886') {
              return 'TW';
            } else if (potentialCode == '64') {
              return 'NZ';
            } else if (potentialCode == '27') {
              return 'ZA';
            } else if (potentialCode == '20') {
              return 'EG';
            } else if (potentialCode == '234') {
              return 'NG';
            } else if (potentialCode == '254') {
              return 'KE';
            } else if (potentialCode == '233') {
              return 'GH';
            } else if (potentialCode == '54') {
              return 'AR';
            } else if (potentialCode == '56') {
              return 'CL';
            } else if (potentialCode == '57') {
              return 'CO';
            } else if (potentialCode == '51') {
              return 'PE';
            } else if (potentialCode == '58') {
              return 'VE';
            }
          }
        }
      }
    }
    
    // Default to Italy if no valid phone number found
    return 'IT';
  }

  List<DropdownMenuItem<String>> _getCountryCodeItems() {
    return [
      const DropdownMenuItem(value: 'IT', child: Text('🇮🇹 +39')),
      const DropdownMenuItem(value: 'CH', child: Text('🇨🇭 +41')),
      const DropdownMenuItem(value: 'US', child: Text('🇺🇸 +1')),
      const DropdownMenuItem(value: 'GB', child: Text('🇬🇧 +44')),
      const DropdownMenuItem(value: 'DE', child: Text('🇩🇪 +49')),
      const DropdownMenuItem(value: 'FR', child: Text('🇫🇷 +33')),
      const DropdownMenuItem(value: 'ES', child: Text('🇪🇸 +34')),
      const DropdownMenuItem(value: 'IN', child: Text('🇮🇳 +91')),
      const DropdownMenuItem(value: 'CN', child: Text('🇨🇳 +86')),
      const DropdownMenuItem(value: 'JP', child: Text('🇯🇵 +81')),
      const DropdownMenuItem(value: 'BR', child: Text('🇧🇷 +55')),
      const DropdownMenuItem(value: 'MX', child: Text('🇲🇽 +52')),
      const DropdownMenuItem(value: 'RU', child: Text('🇷🇺 +7')),
      const DropdownMenuItem(value: 'AU', child: Text('🇦🇺 +61')),
      const DropdownMenuItem(value: 'CA', child: Text('🇨🇦 +1')),
      const DropdownMenuItem(value: 'RO', child: Text('🇷🇴 +40')),
      const DropdownMenuItem(value: 'PT', child: Text('🇵🇹 +351')),
      const DropdownMenuItem(value: 'KR', child: Text('🇰🇷 +82')),
      const DropdownMenuItem(value: 'TH', child: Text('🇹🇭 +66')),
      const DropdownMenuItem(value: 'VN', child: Text('🇻🇳 +84')),
      const DropdownMenuItem(value: 'PH', child: Text('🇵🇭 +63')),
      const DropdownMenuItem(value: 'MY', child: Text('🇲🇾 +60')),
      const DropdownMenuItem(value: 'SG', child: Text('🇸🇬 +65')),
      const DropdownMenuItem(value: 'HK', child: Text('🇭🇰 +852')),
      const DropdownMenuItem(value: 'TW', child: Text('🇹🇼 +886')),
      const DropdownMenuItem(value: 'NZ', child: Text('🇳🇿 +64')),
      const DropdownMenuItem(value: 'ZA', child: Text('🇿🇦 +27')),
      const DropdownMenuItem(value: 'EG', child: Text('🇪🇬 +20')),
      const DropdownMenuItem(value: 'NG', child: Text('🇳🇬 +234')),
      const DropdownMenuItem(value: 'KE', child: Text('🇰🇪 +254')),
      const DropdownMenuItem(value: 'GH', child: Text('🇬🇭 +233')),
      const DropdownMenuItem(value: 'AR', child: Text('🇦🇷 +54')),
      const DropdownMenuItem(value: 'CL', child: Text('🇨🇱 +56')),
      const DropdownMenuItem(value: 'CO', child: Text('🇨🇴 +57')),
      const DropdownMenuItem(value: 'PE', child: Text('🇵🇪 +51')),
      const DropdownMenuItem(value: 'VE', child: Text('🇻🇪 +58')),
    ];
  }

  String _getCountryDialCode(String countryCode) {
    switch (countryCode) {
      case 'IT': return '39';
      case 'CH': return '41';
      case 'US': return '1';
      case 'GB': return '44';
      case 'DE': return '49';
      case 'FR': return '33';
      case 'ES': return '34';
      case 'IN': return '91';
      case 'CN': return '86';
      case 'JP': return '81';
      case 'BR': return '55';
      case 'MX': return '52';
      case 'RU': return '7';
      case 'AU': return '61';
      case 'CA': return '1';
      case 'RO': return '40';
      case 'PT': return '351';
      case 'KR': return '82';
      case 'TH': return '66';
      case 'VN': return '84';
      case 'PH': return '63';
      case 'MY': return '60';
      case 'SG': return '65';
      case 'HK': return '852';
      case 'TW': return '886';
      case 'NZ': return '64';
      case 'ZA': return '27';
      case 'EG': return '20';
      case 'NG': return '234';
      case 'KE': return '254';
      case 'GH': return '233';
      case 'AR': return '54';
      case 'CL': return '56';
      case 'CO': return '57';
      case 'PE': return '51';
      case 'VE': return '58';
      default: return '39'; // Default to Italy
    }
  }

  void _validateForm() {
    final isValid = _formKey.currentState?.validate() ?? false;
    widget.onValidationChanged(isValid);
  }

  void _updateData() {
    final data = {
      'firstName': _firstNameController.text,
      'lastName': _lastNameController.text,
      'email': _emailController.text,
      'phoneNumber': _phoneNumber.isNotEmpty ? _phoneNumber : _phoneController.text,
      'birthDate': _birthDate,
      'address1': _address1Controller.text,
      'address2': _address2Controller.text,
      'cityName': _cityController.text,
      'region': _regionController.text,
      'state': _stateController.text,
      'zipCode': _zipCodeController.text,
    };
    widget.onDataChanged(data);
  }

  Future<void> _selectDate(BuildContext context) async {
    final initialDate = _birthDate ?? DateTime.now().subtract(const Duration(days: 365 * 18));
    final firstDate = DateTime(1900);
    final lastDate = DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (pickedDate != null && pickedDate != _birthDate) {
      setState(() {
        _birthDate = pickedDate;
      });
      _onFormChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      onChanged: _validateForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          // First Name
          TextFormField(
            controller: _firstNameController,
            decoration: const InputDecoration(
              labelText: 'First Name *',
              hintText: 'Enter your first name',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your first name';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Last Name
          TextFormField(
            controller: _lastNameController,
            decoration: const InputDecoration(
              labelText: 'Last Name *',
              hintText: 'Enter your last name',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your last name';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Email
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email *',
              hintText: 'Enter your email address',
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your email';
              }
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                return 'Please enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Phone
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Phone Number',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // Country Code Dropdown
                  Container(
                    width: 120,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        bottomLeft: Radius.circular(4),
                      ),
                    ),
                    child: DropdownButtonFormField<String>(
                      value: _selectedCountryCode,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 16),
                      ),
                      items: _getCountryCodeItems(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCountryCode = value;
                          });
                          _onFormChanged();
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Select country';
                        }
                        return null;
                      },
                    ),
                  ),
                  // Phone Number Field
                  Expanded(
                    child: TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: 'Enter your phone number',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(4),
                            bottomRight: Radius.circular(4),
                          ),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      ),
                      keyboardType: TextInputType.phone,
                      onChanged: (value) {
                        setState(() {
                          _phoneNumber = '+${_getCountryDialCode(_selectedCountryCode)}$value';
                        });
                        _onFormChanged();
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your phone number';
                        }
                        
                        // Check phone number length (9-13 digits)
                        String cleanNumber = value.replaceAll(RegExp(r'[^\d]'), '');
                        if (cleanNumber.length < 9 || cleanNumber.length > 13) {
                          return 'Phone number must be between 9-13 digits';
                        }
                        
                        if (!PhoneValidationHelper.isValidPhoneNumber(value, _selectedCountryCode)) {
                          return PhoneValidationHelper.getValidationMessage(_selectedCountryCode);
                        }
                        
                        return null;
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Birth Date
          InkWell(
            onTap: () => _selectDate(context),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Birth Date',
                hintText: 'Select your birth date',
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _birthDate == null
                        ? 'Select your birth date'
                        : DateFormat('MM/dd/yyyy').format(_birthDate!),
                    style: TextStyle(
                      color: _birthDate == null ? Colors.grey : Colors.black,
                    ),
                  ),
                  const Icon(Icons.calendar_today),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Address Line 1
          TextFormField(
            controller: _address1Controller,
            decoration: const InputDecoration(
              labelText: 'Address Line 1',
              hintText: 'Enter your street address',
            ),
          ),
          const SizedBox(height: 16),

          // Address Line 2
          TextFormField(
            controller: _address2Controller,
            decoration: const InputDecoration(
              labelText: 'Address Line 2',
              hintText: 'Apartment, suite, unit, etc.',
            ),
          ),
          const SizedBox(height: 16),

          // City
          TextFormField(
            controller: _cityController,
            decoration: const InputDecoration(
              labelText: 'City',
              hintText: 'Enter your city',
            ),
          ),
          const SizedBox(height: 16),

          // // Region
          // TextFormField(
          //   controller: _regionController,
          //   decoration: const InputDecoration(
          //     labelText: 'Region',
          //     hintText: 'Enter your region',
          //   ),
          // ),
          // const SizedBox(height: 16),

          // State
          TextFormField(
            controller: _stateController,
            decoration: const InputDecoration(
              labelText: 'State/Province',
              hintText: 'Enter your state or province',
            ),
          ),
          const SizedBox(height: 16),

          // Zip Code
          TextFormField(
            controller: _zipCodeController,
            decoration: const InputDecoration(
              labelText: 'Zip/Postal Code',
              hintText: 'Enter your zip or postal code',
            ),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }
}
