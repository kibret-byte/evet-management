//
// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import '../../models/event.dart';
//
// class EventListItem extends StatelessWidget {
//   final Event event;
//   final VoidCallback onDelete;
//
//   const EventListItem({
//     super.key,
//     required this.event,
//     required this.onDelete,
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
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Event Image
//           ClipRRect(
//             borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//             child: event.imageUrl != null && event.imageUrl!.isNotEmpty
//                 ? Image.network(
//               event.imageUrl!,
//               height: 120,
//               width: double.infinity,
//               fit: BoxFit.cover,
//               errorBuilder: (context, error, stackTrace) {
//                 return Container(
//                   height: 120,
//                   width: double.infinity,
//                   color: Colors.grey[300],
//                   child: const Icon(
//                     Icons.image_not_supported,
//                     size: 48,
//                     color: Colors.grey,
//                   ),
//                 );
//               },
//             )
//                 : Container(
//               height: 120,
//               width: double.infinity,
//               color: Colors.grey[300],
//               child: const Icon(
//                 Icons.image,
//                 size: 48,
//                 color: Colors.grey,
//               ),
//             ),
//           ),
//
//           // Event Details
//           Padding(
//             padding: const EdgeInsets.all(12.0),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Expanded(
//                       child: Text(
//                         event.title ?? 'Untitled Event',
//                         style: const TextStyle(
//                           fontWeight: FontWeight.bold,
//                           fontSize: 18,
//                         ),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                     ),
//                     PopupMenuButton<String>(
//                       icon: const Icon(Icons.more_vert),
//                       onSelected: (value) {
//                         if (value == 'delete') {
//                           onDelete();
//                         }
//                       },
//                       itemBuilder: (context) => [
//                         const PopupMenuItem(
//                           value: 'view',
//                           child: Text('View Details'),
//                         ),
//                         const PopupMenuItem(
//                           value: 'edit',
//                           child: Text('Edit Event'),
//                         ),
//                         const PopupMenuItem(
//                           value: 'delete',
//                           child: Text('Delete Event'),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 8),
//                 if (event.startDate != null)
//                   Row(
//                     children: [
//                       const Icon(
//                         Icons.calendar_today,
//                         size: 16,
//                         color: Colors.grey,
//                       ),
//                       const SizedBox(width: 8),
//                       Text(
//                         DateFormat('MMM dd, yyyy').format(event.startDate!),
//                         style: TextStyle(
//                           color: theme.textTheme.bodySmall?.color,
//                         ),
//                       ),
//                     ],
//                   ),
//                 const SizedBox(height: 4),
//                 if (event.location != null)
//                   Row(
//                     children: [
//                       const Icon(
//                         Icons.location_on,
//                         size: 16,
//                         color: Colors.grey,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           event.location!,
//                           style: TextStyle(
//                             color: theme.textTheme.bodySmall?.color,
//                           ),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//                     ],
//                   ),
//                 const SizedBox(height: 8),
//                 Row(
//                   children: [
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 8,
//                         vertical: 2,
//                       ),
//                       decoration: BoxDecoration(
//                         color: _getStatusColor(event.status),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       child: Text(
//                         event.status ?? 'pending',
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 12,
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     if (event.isPublic == true)
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 8,
//                           vertical: 2,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.blue,
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: const Text(
//                           'Public',
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 12,
//                           ),
//                         ),
//                       )
//                     else
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 8,
//                           vertical: 2,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.grey,
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: const Text(
//                           'Private',
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontSize: 12,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Color _getStatusColor(String? status) {
//     switch (status?.toLowerCase()) {
//       case 'active':
//         return Colors.green;
//       case 'completed':
//         return Colors.blue;
//       case 'cancelled':
//         return Colors.red;
//       case 'pending':
//         return Colors.orange;
//       default:
//         return Colors.grey;
//     }
//   }
// }
