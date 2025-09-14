class BroadcastSummary {
  final String id;
  final String name;
  final String broadcastId;
  final String createdBy;
  final DateTime createdAt;
  final int participantsCount;
  final List<String> participants;
  final DateTime? lastMessageTime;

  BroadcastSummary({
    required this.id,
    required this.name,
    required this.broadcastId,
    required this.createdBy,
    required this.createdAt,
    required this.participantsCount,
    required this.participants,
    required this.lastMessageTime,
  });
}
