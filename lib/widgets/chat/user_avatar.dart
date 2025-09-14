import 'package:flutter/material.dart';
import 'package:final_event/models/user.dart';

class UserAvatar extends StatelessWidget {
  final User? user;
  final double radius;
  final Color? backgroundColor;
  final Color? textColor;

  const UserAvatar({
    super.key,
    this.user,
    this.radius = 20,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final defaultBackgroundColor = Theme.of(context).primaryColor;
    final defaultTextColor = Colors.white;

    if (user == null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: backgroundColor ?? defaultBackgroundColor,
        child: Icon(
          Icons.person,
          size: radius * 1.2,
          color: textColor ?? defaultTextColor,
        ),
      );
    }

    if (user!.profilePictureUrl != null && user!.profilePictureUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: backgroundColor ?? defaultBackgroundColor,
        child: ClipOval(
          child: Image.network(
            user!.profilePictureUrl!,
            fit: BoxFit.cover,
            width: radius * 2,
            height: radius * 2,
            errorBuilder: (context, error, stackTrace) {
              // Show initials on error
              return Center(
                child: Text(
                  _getInitials(user!),
                  style: TextStyle(
                    color: textColor ?? defaultTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: radius * 0.8,
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? defaultBackgroundColor,
      child: Text(
        _getInitials(user!),
        style: TextStyle(
          color: textColor ?? defaultTextColor,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }

  String _getInitials(User user) {
    if (user.firstName.isEmpty && user.lastName.isEmpty) {
      return '?';
    }

    final firstInitial = user.firstName.isNotEmpty ? user.firstName[0].toUpperCase() : '';
    final lastInitial = user.lastName.isNotEmpty ? user.lastName[0].toUpperCase() : '';

    return '$firstInitial$lastInitial';
  }
}
