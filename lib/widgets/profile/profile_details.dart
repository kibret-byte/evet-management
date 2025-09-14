import 'package:flutter/material.dart';
import 'package:final_event/models/artist_profile.dart';

class ProfileDetails extends StatelessWidget {
  final ArtistProfile profile;
  
  const ProfileDetails({
    super.key,
    required this.profile,
  });
  
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Email
        _buildDetailItem(
          context,
          Icons.email,
          'Email',
          profile.email,
        ),
        
        // Phone
        _buildDetailItem(
          context,
          Icons.phone,
          'Phone',
          profile.phoneNumber??"",
        ),
        
        // Address
        _buildDetailItem(
          context,
          Icons.location_on,
          'Address',
          _formatAddress(),
        ),
        
        // Birth Date
        if (profile.birthDate != null)
          _buildDetailItem(
            context,
            Icons.cake,
            'Birth Date',
            '${profile.birthDate!.day}/${profile.birthDate!.month}/${profile.birthDate!.year}',
          ),
      ],
    );
  }
  
  Widget _buildDetailItem(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: Theme.of(context).primaryColor,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  String _formatAddress() {
    final parts = [
      profile.address1,
      profile.address2,
      profile.cityName,
      profile.region,
      profile.state,
      profile.zipCode,
    ].where((part) => part != null && part.isNotEmpty).toList();
    
    return parts.join(', ');
  }
}
