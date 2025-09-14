
import '../providers/auth_provider.dart';
enum UserRole { serviceProvider, admin, client }

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.admin:
        return 'Administrator';
      case UserRole.serviceProvider:
        return 'Artist';

      case UserRole.client:
        return 'User';
    }
  }

  String get value {
    return toString().split('.').last;
  }

  static UserRole fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'artist':
        return UserRole.serviceProvider;
      case 'user':
        return UserRole.client;
      default:
        return UserRole.client;
    }
  }
}
