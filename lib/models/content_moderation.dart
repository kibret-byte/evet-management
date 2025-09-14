import 'package:cloud_firestore/cloud_firestore.dart';

enum ContentType { message, broadcast, event, profile, comment }

enum ReportReason {
  spam,
  inappropriate,
  harassment,
  violence,
  hate_speech,
  fake_news,
  copyright,
  other
}

enum ModerationStatus { pending, reviewed, approved, rejected, removed }

enum ModerationAction { warn, suspend, ban, remove_content }

class ContentReport {
  final String id;
  final String reportedContentId;
  final ContentType contentType;
  final String reporterId;
  final String contentOwnerId;
  final ReportReason reason;
  final String description;
  final DateTime reportedAt;
  final ModerationStatus status;
  final String? moderatorId;
  final DateTime? reviewedAt;
  final String? moderatorNotes;
  final ModerationAction? action;
  final DateTime? actionTakenAt;

  ContentReport({
    required this.id,
    required this.reportedContentId,
    required this.contentType,
    required this.reporterId,
    required this.contentOwnerId,
    required this.reason,
    required this.description,
    required this.reportedAt,
    this.status = ModerationStatus.pending,
    this.moderatorId,
    this.reviewedAt,
    this.moderatorNotes,
    this.action,
    this.actionTakenAt,
  });

  factory ContentReport.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ContentReport.fromMap(doc.id, data);
  }

  factory ContentReport.fromMap(String id, Map<String, dynamic> data) {
    return ContentReport(
      id: id,
      reportedContentId: data['reportedContentId'] ?? '',
      contentType: _contentTypeFromString(data['contentType']),
      reporterId: data['reporterId'] ?? '',
      contentOwnerId: data['contentOwnerId'] ?? '',
      reason: _reportReasonFromString(data['reason']),
      description: data['description'] ?? '',
      reportedAt: (data['reportedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: _moderationStatusFromString(data['status']),
      moderatorId: data['moderatorId'],
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      moderatorNotes: data['moderatorNotes'],
      action: data['action'] != null ? _moderationActionFromString(data['action']) : null,
      actionTakenAt: (data['actionTakenAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'reportedContentId': reportedContentId,
      'contentType': contentType.toString(),
      'reporterId': reporterId,
      'contentOwnerId': contentOwnerId,
      'reason': reason.toString(),
      'description': description,
      'reportedAt': Timestamp.fromDate(reportedAt),
      'status': status.toString(),
      'moderatorId': moderatorId,
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'moderatorNotes': moderatorNotes,
      'action': action?.toString(),
      'actionTakenAt': actionTakenAt != null ? Timestamp.fromDate(actionTakenAt!) : null,
    };
  }

  static ContentType _contentTypeFromString(String? typeStr) {
    if (typeStr == null) return ContentType.message;
    
    switch (typeStr) {
      case 'ContentType.message':
        return ContentType.message;
      case 'ContentType.broadcast':
        return ContentType.broadcast;
      case 'ContentType.event':
        return ContentType.event;
      case 'ContentType.profile':
        return ContentType.profile;
      case 'ContentType.comment':
        return ContentType.comment;
      default:
        return ContentType.message;
    }
  }

  static ReportReason _reportReasonFromString(String? reasonStr) {
    if (reasonStr == null) return ReportReason.other;
    
    switch (reasonStr) {
      case 'ReportReason.spam':
        return ReportReason.spam;
      case 'ReportReason.inappropriate':
        return ReportReason.inappropriate;
      case 'ReportReason.harassment':
        return ReportReason.harassment;
      case 'ReportReason.violence':
        return ReportReason.violence;
      case 'ReportReason.hate_speech':
        return ReportReason.hate_speech;
      case 'ReportReason.fake_news':
        return ReportReason.fake_news;
      case 'ReportReason.copyright':
        return ReportReason.copyright;
      case 'ReportReason.other':
        return ReportReason.other;
      default:
        return ReportReason.other;
    }
  }

  static ModerationStatus _moderationStatusFromString(String? statusStr) {
    if (statusStr == null) return ModerationStatus.pending;
    
    switch (statusStr) {
      case 'ModerationStatus.pending':
        return ModerationStatus.pending;
      case 'ModerationStatus.reviewed':
        return ModerationStatus.reviewed;
      case 'ModerationStatus.approved':
        return ModerationStatus.approved;
      case 'ModerationStatus.rejected':
        return ModerationStatus.rejected;
      case 'ModerationStatus.removed':
        return ModerationStatus.removed;
      default:
        return ModerationStatus.pending;
    }
  }

  static ModerationAction _moderationActionFromString(String? actionStr) {
    if (actionStr == null) return ModerationAction.warn;
    
    switch (actionStr) {
      case 'ModerationAction.warn':
        return ModerationAction.warn;
      case 'ModerationAction.suspend':
        return ModerationAction.suspend;
      case 'ModerationAction.ban':
        return ModerationAction.ban;
      case 'ModerationAction.remove_content':
        return ModerationAction.remove_content;
      default:
        return ModerationAction.warn;
    }
  }
}

class UserBlock {
  final String id;
  final String blockerId;
  final String blockedUserId;
  final DateTime blockedAt;
  final String? reason;

  UserBlock({
    required this.id,
    required this.blockerId,
    required this.blockedUserId,
    required this.blockedAt,
    this.reason,
  });

  factory UserBlock.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserBlock.fromMap(doc.id, data);
  }

  factory UserBlock.fromMap(String id, Map<String, dynamic> data) {
    return UserBlock(
      id: id,
      blockerId: data['blockerId'] ?? '',
      blockedUserId: data['blockedUserId'] ?? '',
      blockedAt: (data['blockedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reason: data['reason'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'blockerId': blockerId,
      'blockedUserId': blockedUserId,
      'blockedAt': Timestamp.fromDate(blockedAt),
      'reason': reason,
    };
  }
}

class ContentFilter {
  final List<String> bannedWords;
  final List<String> bannedPatterns;
  final bool enableAutoModeration;
  final bool enableProfanityFilter;
  final bool enableSpamDetection;

  ContentFilter({
    this.bannedWords = const [],
    this.bannedPatterns = const [],
    this.enableAutoModeration = true,
    this.enableProfanityFilter = true,
    this.enableSpamDetection = true,
  });

  factory ContentFilter.fromMap(Map<String, dynamic> data) {
    return ContentFilter(
      bannedWords: List<String>.from(data['bannedWords'] ?? []),
      bannedPatterns: List<String>.from(data['bannedPatterns'] ?? []),
      enableAutoModeration: data['enableAutoModeration'] ?? true,
      enableProfanityFilter: data['enableProfanityFilter'] ?? true,
      enableSpamDetection: data['enableSpamDetection'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bannedWords': bannedWords,
      'bannedPatterns': bannedPatterns,
      'enableAutoModeration': enableAutoModeration,
      'enableProfanityFilter': enableProfanityFilter,
      'enableSpamDetection': enableSpamDetection,
    };
  }
} 