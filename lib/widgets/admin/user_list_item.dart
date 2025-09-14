// import 'package:flutter/material.dart';
// import '../../widgets/common/cached_profile_image.dart';
//
// class UserListItem extends StatelessWidget {
//   final UserDetails user;
//   final VoidCallback onDelete;
//   final Function(String) onRoleChange;
//
//   const UserListItem({
//     super.key,
//     required this.user,
//     required this.onDelete,
//     required this.onRoleChange,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//
//     return Card(
//       margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
//       elevation: 2,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(12.0),
//         child: Row(
//           children: [
//             CachedProfileImage(
//               imageUrl: user.profilePictureUrl,
//               width: 100, height: 100,
//             ),
//             const SizedBox(width: 16),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     user.displayName ?? 'Unknown User',
//                     style: const TextStyle(
//                       fontWeight: FontWeight.bold,
//                       fontSize: 16,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     user.email ?? 'No email',
//                     style: TextStyle(
//                       color: theme.textTheme.bodySmall?.color,
//                       fontSize: 14,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 8,
//                           vertical: 2,
//                         ),
//                         decoration: BoxDecoration(
//                           color: _getRoleColor(user.userType),
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: Text(
//                           user.userType ?? 'user',
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 12,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       if (user.isVerified == true)
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 8,
//                             vertical: 2,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.green,
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: const Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Icon(
//                                 Icons.verified,
//                                 color: Colors.white,
//                                 size: 12,
//                               ),
//                               SizedBox(width: 4),
//                               Text(
//                                 'Verified',
//                                 style: TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 12,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//             PopupMenuButton<String>(
//               icon: const Icon(Icons.more_vert),
//               onSelected: (value) {
//                 if (value == 'delete') {
//                   onDelete();
//                 } else if (value.startsWith('role_')) {
//                   final role = value.substring(5);
//                   onRoleChange(role);
//                 }
//               },
//               itemBuilder: (context) => [
//                 const PopupMenuItem(
//                   value: 'role_user',
//                   child: Text('Set as User'),
//                 ),
//                 const PopupMenuItem(
//                   value: 'role_artist',
//                   child: Text('Set as Artist'),
//                 ),
//                 const PopupMenuItem(
//                   value: 'role_organizer',
//                   child: Text('Set as Organizer'),
//                 ),
//                 const PopupMenuItem(
//                   value: 'role_admin',
//                   child: Text('Set as Admin'),
//                 ),
//                 const PopupMenuDivider(),
//                 const PopupMenuItem(
//                   value: 'delete',
//                   child: Text('Delete User'),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Color _getRoleColor(String? role) {
//     switch (role) {
//       case 'admin':
//         return Colors.red;
//       case 'artist':
//         return Colors.purple;
//       case 'organizer':
//         return Colors.blue;
//       default:
//         return Colors.grey;
//     }
//   }
// }
