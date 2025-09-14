import 'package:cloud_firestore/cloud_firestore.dart';

enum ReportType {
  user,
  system,
}

enum ReportStatus {
  pending,
  resolved,
  rejected,
}

enum ReportedItemType {
  event,
  user,
  comment,
  profile,
  content,
}

class Report {
  final String id;
  final ReportType type;
  final String reportedItemId;
  final ReportedItemType reportedItemType;
  final String reporterId;
  final String reporterName;
  final String reason;
  final String? description;
  final List<String> evidenceUrls;
  final ReportStatus status;
  final String? resolutionNotes;
  final String? resolvedBy;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final Map<String, dynamic>? metadata;

  Report({
    required this.id,
    required this.type,
    required this.reportedItemId,
    required this.reportedItemType,
    required this.reporterId,
    required this.reporterName,
    required this.reason,
    this.description,
    this.evidenceUrls = const [],
    required this.status,
    this.resolutionNotes,
    this.resolvedBy,
    required this.createdAt,
    this.updatedAt,
    this.metadata,
  });

  factory Report.fromFirestore(DocumentSnapshot doc) {
    try {
      final data = doc.data() as Map<String, dynamic>;

      return Report(
        id: doc.id,
        type: _parseReportType(data['type']),
        reportedItemId: data['reportedItemId']?.toString() ?? '',
        reportedItemType: _parseReportedItemType(data['reportedItemType']),
        reporterId: data['reporterId']?.toString() ?? '',
        reporterName: data['reporterName']?.toString() ?? 'Anonymous',
        reason: data['reason']?.toString() ?? '',
        description: data['description']?.toString(),
        evidenceUrls: _parseEvidenceUrls(data['evidenceUrls']),
        status: _parseReportStatus(data['status']),
        resolutionNotes: data['resolutionNotes']?.toString(),
        resolvedBy: data['resolvedBy']?.toString(),
        createdAt: _parseDateTime(data['createdAt']) ?? DateTime.now(),
        updatedAt: _parseDateTime(data['updatedAt']),
        metadata: data['metadata'] is Map ? Map<String, dynamic>.from(data['metadata']) : null,
      );
    } catch (e) {
      // Return a default report if parsing fails
      return Report(
        id: doc.id,
        type: ReportType.user,
        reportedItemId: '',
        reportedItemType: ReportedItemType.content,
        reporterId: '',
        reporterName: 'Anonymous',
        reason: 'Error parsing report data',
        status: ReportStatus.pending,
        createdAt: DateTime.now(),
      );
    }
  }

  factory Report.fromMap(Map<String, dynamic> data) {
    try {
      return Report(
        id: data['id']?.toString() ?? '',
        type: _parseReportType(data['type']),
        reportedItemId: data['reportedItemId']?.toString() ?? '',
        reportedItemType: _parseReportedItemType(data['reportedItemType']),
        reporterId: data['reporterId']?.toString() ?? '',
        reporterName: data['reporterName']?.toString() ?? 'Anonymous',
        reason: data['reason']?.toString() ?? '',
        description: data['description']?.toString(),
        evidenceUrls: _parseEvidenceUrls(data['evidenceUrls']),
        status: _parseReportStatus(data['status']),
        resolutionNotes: data['resolutionNotes']?.toString(),
        resolvedBy: data['resolvedBy']?.toString(),
        createdAt: _parseDateTime(data['createdAt']) ?? DateTime.now(),
        updatedAt: _parseDateTime(data['updatedAt']),
        metadata: data['metadata'] is Map ? Map<String, dynamic>.from(data['metadata']) : null,
      );
    } catch (e) {
      // Return a default report if parsing fails
      return Report(
        id: data['id']?.toString() ?? '',
        type: ReportType.user,
        reportedItemId: '',
        reportedItemType: ReportedItemType.content,
        reporterId: '',
        reporterName: 'Anonymous',
        reason: 'Error parsing report data',
        status: ReportStatus.pending,
        createdAt: DateTime.now(),
      );
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.toString().split('.').last,
      'reportedItemId': reportedItemId,
      'reportedItemType': reportedItemType.toString().split('.').last,
      'reporterId': reporterId,
      'reporterName': reporterName,
      'reason': reason,
      'description': description,
      'evidenceUrls': evidenceUrls,
      'status': status.toString().split('.').last,
      'resolutionNotes': resolutionNotes,
      'resolvedBy': resolvedBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'metadata': metadata,
    };
  }

  static ReportType _parseReportType(dynamic type) {
    if (type == null) return ReportType.user;
    
    final typeString = type.toString().toLowerCase();
    switch (typeString) {
      case 'user':
        return ReportType.user;
      case 'system':
        return ReportType.system;
      default:
        return ReportType.user;
    }
  }

  static ReportStatus _parseReportStatus(dynamic status) {
    if (status == null) return ReportStatus.pending;
    
    final statusString = status.toString().toLowerCase();
    switch (statusString) {
      case 'pending':
        return ReportStatus.pending;
      case 'resolved':
        return ReportStatus.resolved;
      case 'rejected':
        return ReportStatus.rejected;
      default:
        return ReportStatus.pending;
    }
  }

  static ReportedItemType _parseReportedItemType(dynamic type) {
    if (type == null) return ReportedItemType.content;
    
    final typeString = type.toString().toLowerCase();
    switch (typeString) {
      case 'event':
        return ReportedItemType.event;
      case 'user':
        return ReportedItemType.user;
      case 'comment':
        return ReportedItemType.comment;
      case 'profile':
        return ReportedItemType.profile;
      case 'content':
        return ReportedItemType.content;
      default:
        return ReportedItemType.content;
    }
  }

  static List<String> _parseEvidenceUrls(dynamic evidenceUrls) {
    if (evidenceUrls == null) return [];
    if (evidenceUrls is List) {
      return evidenceUrls.map((url) => url.toString()).toList();
    }
    return [];
  }

  static DateTime? _parseDateTime(dynamic date) {
    if (date == null) return null;
    if (date is Timestamp) return date.toDate();
    if (date is DateTime) return date;
    if (date is String) {
      try {
        return DateTime.parse(date);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Report copyWith({
    String? id,
    ReportType? type,
    String? reportedItemId,
    ReportedItemType? reportedItemType,
    String? reporterId,
    String? reporterName,
    String? reason,
    String? description,
    List<String>? evidenceUrls,
    ReportStatus? status,
    String? resolutionNotes,
    String? resolvedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
  }) {
    return Report(
      id: id ?? this.id,
      type: type ?? this.type,
      reportedItemId: reportedItemId ?? this.reportedItemId,
      reportedItemType: reportedItemType ?? this.reportedItemType,
      reporterId: reporterId ?? this.reporterId,
      reporterName: reporterName ?? this.reporterName,
      reason: reason ?? this.reason,
      description: description ?? this.description,
      evidenceUrls: evidenceUrls ?? this.evidenceUrls,
      status: status ?? this.status,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      resolvedBy: resolvedBy ?? this.resolvedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  // Helper getters
  String get statusDisplayName {
    switch (status) {
      case ReportStatus.pending:
        return 'Pending';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.rejected:
        return 'Rejected';
    }
  }

  String get typeDisplayName {
    switch (type) {
      case ReportType.user:
        return 'User Report';
      case ReportType.system:
        return 'System Report';
    }
  }

  String get reportedItemTypeDisplayName {
    switch (reportedItemType) {
      case ReportedItemType.event:
        return 'Event';
      case ReportedItemType.user:
        return 'User';
      case ReportedItemType.comment:
        return 'Comment';
      case ReportedItemType.profile:
        return 'Profile';
      case ReportedItemType.content:
        return 'Content';
    }
  }

  bool get isPending => status == ReportStatus.pending;
  bool get isResolved => status == ReportStatus.resolved;
  bool get isRejected => status == ReportStatus.rejected;
}
// TODO Implement this library.
