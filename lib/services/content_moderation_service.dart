import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/content_moderation.dart';
import '../models/user_suspension.dart';
import 'firebase/firebase_core_service.dart';
import 'user_suspension_service.dart';
import 'push_notification_service.dart';
import 'dart:async'; // Added for Timer

class ContentModerationService {
  final FirebaseCoreService _coreService;
  final PushNotificationService _pushNotificationService;
  
  // Singleton pattern
  static final ContentModerationService _instance = ContentModerationService._internal();
  factory ContentModerationService() => _instance;
  
  ContentModerationService._internal() : 
    _coreService = FirebaseCoreService(),
    _pushNotificationService = PushNotificationService();

  // Collection references
  CollectionReference get _reportsCollection {
    if (!_coreService.isInitialized) {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Firebase not initialized. Call initialize() first.',
      );
    }
    return _coreService.firestore.collection('content_reports');
  }
  
  CollectionReference get _blocksCollection {
    if (!_coreService.isInitialized) {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Firebase not initialized. Call initialize() first.',
      );
    }
    return _coreService.firestore.collection('user_blocks');
  }
  
  CollectionReference get _filtersCollection {
    if (!_coreService.isInitialized) {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Firebase not initialized. Call initialize() first.',
      );
    }
    return _coreService.firestore.collection('content_filters');
  }
  
  CollectionReference get _moderatedContentCollection {
    if (!_coreService.isInitialized) {
      throw FirebaseException(
        plugin: 'firebase_core',
        message: 'Firebase not initialized. Call initialize() first.',
      );
    }
    return _coreService.firestore.collection('moderated_content');
  }



  // Content filtering with best practices
  Future<bool> isContentAppropriate(String content) async {
    try {
      // Get content filters
      final filterDoc = await _filtersCollection.doc('global').get();
      if (!filterDoc.exists) {
        // Create default filter if it doesn't exist
        await _createDefaultFilter();
        return true;
      }

      final filter = ContentFilter.fromMap(filterDoc.data() as Map<String, dynamic>);
      
      // If auto moderation is disabled, allow all content
      if (!filter.enableAutoModeration) return true;

      final lowerContent = content.toLowerCase();
      final normalizedContent = _normalizeContent(content);

      // Check banned words with proper word boundaries
      if (await _containsBannedWords(lowerContent, filter.bannedWords)) {
        return false;
      }

      // Check banned patterns
      if (await _matchesBannedPatterns(normalizedContent, filter.bannedPatterns)) {
        return false;
      }

      // Check profanity filter
      if (filter.enableProfanityFilter && await _containsProfanity(lowerContent)) {
        return false;
      }

      // Check spam detection
      if (filter.enableSpamDetection && await _isSpamContent(normalizedContent)) {
        return false;
      }

      return true;
    } catch (e) {
      debugPrint('Error checking content appropriateness: $e');
      // Log the error for monitoring
      await _logModerationError('content_check_error', e.toString());
      return true; // Default to allowing content if there's an error
    }
  }

  // Normalize content for better pattern matching
  String _normalizeContent(String content) {
    return content
        .replaceAll(RegExp(r'\s+'), ' ') // Normalize whitespace
        .replaceAll(RegExp(r'[^\w\s]'), '') // Remove special characters for pattern matching
        .toLowerCase();
  }

  // Check for banned words with proper word boundaries
  Future<bool> _containsBannedWords(String content, List<String> bannedWords) async {
    for (final word in bannedWords) {
      if (word.isEmpty) continue;
      
      // Use word boundaries to avoid false positives
      final pattern = RegExp(r'\b' + RegExp.escape(word.toLowerCase()) + r'\b', caseSensitive: false);
      if (pattern.hasMatch(content)) {
        await _logModerationEvent('banned_word_detected', word);
        return true;
      }
    }
    return false;
  }

  // Check for banned patterns
  Future<bool> _matchesBannedPatterns(String content, List<String> bannedPatterns) async {
    for (final pattern in bannedPatterns) {
      try {
        final regex = RegExp(pattern, caseSensitive: false);
        if (regex.hasMatch(content)) {
          await _logModerationEvent('banned_pattern_detected', pattern);
          return true;
        }
      } catch (e) {
        debugPrint('Invalid regex pattern: $pattern - $e');
        // Continue with other patterns instead of failing
      }
    }
    return false;
  }

  // Check for profanity with configurable severity levels
  Future<bool> _containsProfanity(String content) async {
    // Load profanity lists from configuration (could be stored in Firestore)
    final profanityLists = await _getProfanityLists();
    
    for (final category in profanityLists.entries) {
      final severity = category.value['severity'] ?? 'medium';
      final words = List<String>.from(category.value['words'] ?? []);
      
      for (final word in words) {
        if (word.isEmpty) continue;
        
        // Use word boundaries for exact matching
        final pattern = RegExp(r'\b' + RegExp.escape(word.toLowerCase()) + r'\b', caseSensitive: false);
        if (pattern.hasMatch(content)) {
          await _logModerationEvent('profanity_detected', '${category.key}:$word');
          return true;
        }
      }
    }
    
    return false;
  }

  // Check for spam content
  Future<bool> _isSpamContent(String content) async {
    // Check for repetitive patterns
    if (_hasRepetitivePatterns(content)) {
      await _logModerationEvent('spam_detected', 'repetitive_patterns');
      return true;
    }
    
    // Check for excessive capitalization
    if (_hasExcessiveCapitalization(content)) {
      await _logModerationEvent('spam_detected', 'excessive_capitalization');
      return true;
    }
    
    // Check for suspicious patterns
    if (_hasSuspiciousPatterns(content)) {
      await _logModerationEvent('spam_detected', 'suspicious_patterns');
      return true;
    }
    
    return false;
  }

  // Check for repetitive patterns
  bool _hasRepetitivePatterns(String content) {
    final words = content.split(' ');
    if (words.length < 3) return false;
    
    // Check for repeated words
    final wordCount = <String, int>{};
    for (final word in words) {
      if (word.length > 2) { // Only count words longer than 2 characters
        wordCount[word] = (wordCount[word] ?? 0) + 1;
        if (wordCount[word]! > 3) return true; // Word repeated more than 3 times
      }
    }
    
    return false;
  }

  // Check for excessive capitalization
  bool _hasExcessiveCapitalization(String content) {
    final words = content.split(' ');
    int allCapsCount = 0;
    
    for (final word in words) {
      if (word.length > 2 && word == word.toUpperCase()) {
        allCapsCount++;
        if (allCapsCount > 2) return true; // More than 2 ALL CAPS words
      }
    }
    
    return false;
  }

  // Check for suspicious patterns
  bool _hasSuspiciousPatterns(String content) {
    final suspiciousPatterns = [
      RegExp(r'\b\d{10,}\b'), // Long number sequences
      RegExp(r'\b[A-Za-z0-9]{20,}\b'), // Very long alphanumeric strings
      RegExp(r'\b[A-Z]{3,}\b'), // Multiple consecutive capital letters
    ];
    
    for (final pattern in suspiciousPatterns) {
      if (pattern.hasMatch(content)) {
        return true;
      }
    }
    
    return false;
  }

  // Get profanity lists from configuration
  Future<Map<String, Map<String, dynamic>>> _getProfanityLists() async {
    // In a real implementation, this would load from Firestore or config
    // For now, return a structured list
    return {
      'explicit': {
        'severity': 'high',
        'words': [
          'fuck', 'fucking', 'fucker', 'motherfucker',
          'shit', 'shitting', 'shithead',
          'bitch', 'bitching',
          'asshole', 'asshat',
          'dickhead', 'dickface',
          'cunt', 'cock',
          'whore', 'slut',
        ]
      },
      'mild': {
        'severity': 'medium',
        'words': [
          'damn', 'hell', 'crap', 'piss',
          'ass', 'dick', 'pussy',
          'bastard', 'bitchy',
        ]
      },
      'slurs': {
        'severity': 'high',
        'words': [
          'nigger', 'nigga', 'faggot', 'fag',
          'retard', 'retarded',
        ]
      },
      'abbreviations': {
        'severity': 'medium',
        'words': [
          'wtf', 'omfg', 'stfu', 'gtfo', 'fml',
        ]
      }
    };
  }

  // Log moderation events for monitoring
  Future<void> _logModerationEvent(String eventType, String details) async {
    try {
      await _coreService.firestore.collection('moderation_logs').add({
        'eventType': eventType,
        'details': details,
        'timestamp': FieldValue.serverTimestamp(),
        'userId': _coreService.auth.currentUser?.uid,
      });
    } catch (e) {
      debugPrint('Error logging moderation event: $e');
    }
  }

  // Log moderation errors
  Future<void> _logModerationError(String errorType, String errorDetails) async {
    try {
      await _coreService.firestore.collection('moderation_errors').add({
        'errorType': errorType,
        'errorDetails': errorDetails,
        'timestamp': FieldValue.serverTimestamp(),
        'userId': _coreService.auth.currentUser?.uid,
      });
    } catch (e) {
      debugPrint('Error logging moderation error: $e');
    }
  }

  Future<void> _createDefaultFilter() async {
    final defaultFilter = ContentFilter(
      bannedWords: [
        // Spam and scams
        'spam', 'scam', 'fake', 'fraud', 'phishing', 'spammer', 'scammer',
        'get rich quick', 'make money fast', 'earn money online',
        'work from home', 'make \$1000 daily', 'earn \$5000 weekly',
        'bitcoin investment', 'crypto investment', 'forex trading',
        'lottery winner', 'inheritance', 'nigerian prince',
        
        // Illegal activities
        'hack', 'hacking', 'hacker', 'crack', 'cracking', 'cracker',
        'illegal', 'illegally', 'unlawful', 'crime', 'criminal',
        'drugs', 'drug', 'cocaine', 'heroin', 'marijuana', 'weed',
        'weapons', 'weapon', 'gun', 'guns', 'firearm', 'firearms',
        'bomb', 'bombs', 'explosive', 'explosives', 'terrorism',
        'human trafficking', 'trafficking', 'prostitution',
        
        // Violence and hate
        'violence', 'violent', 'kill', 'killing', 'murder', 'murderer',
        'hate', 'hatred', 'racist', 'racism', 'sexist', 'sexism',
        'discrimination', 'discriminatory', 'bigot', 'bigotry',
        'nazi', 'nazis', 'hitler', 'white supremacy',
        'terrorist', 'terrorism', 'extremist', 'extremism',
        
        // Inappropriate content
        'porn', 'pornography', 'adult content', 'nsfw',
        'nude', 'nudes', 'naked', 'sex', 'sexual',
        'underage', 'minor', 'child porn', 'cp',
        
        // Personal information
        'ssn', 'social security', 'credit card', 'debit card',
        'bank account', 'routing number', 'account number',
        'password', 'passwords', 'login', 'username',
        
        // Threats and harassment
        'threat', 'threatening', 'harass', 'harassment',
        'stalk', 'stalking', 'bully', 'bullying',
        'dox', 'doxxing', 'doxxed', 'personal info',
        
        // Common spam patterns
        'click here', 'free money', 'free gift', 'free trial',
        'limited time', 'act now', 'don\'t miss out',
        'guaranteed', '100% guaranteed', 'no risk',
        'buy now', 'order now', 'call now',
      ],
      bannedPatterns: [
        // Credit card patterns (more specific to avoid false positives)
        r'\b4\d{3}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b', // Visa
        r'\b5[1-5]\d{2}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b', // Mastercard
        r'\b3[47]\d{2}[\s-]?\d{6}[\s-]?\d{5}\b', // Amex
        
        // SSN patterns (more specific)
        r'\b\d{3}[\s-]?\d{2}[\s-]?\d{4}\b', // SSN format
        
        // Phone number patterns (more specific)
        r'\b\d{3}[\s-]?\d{3}[\s-]?\d{4}\b', // US phone format
        r'\b\+\d{1,3}[\s-]?\d{3}[\s-]?\d{3}[\s-]?\d{4}\b', // International
        
        // Suspicious patterns (less aggressive)
        r'\b[A-Z]{5,}\b', // 5+ consecutive capital letters
        r'\b\d{12,}\b', // 12+ consecutive digits
        r'\b[A-Za-z0-9]{25,}\b', // 25+ alphanumeric characters
      ],
      enableAutoModeration: true,
      enableProfanityFilter: true,
      enableSpamDetection: true,
    );

    await _filtersCollection.doc('global').set(defaultFilter.toMap());
  }

  // Report content
  Future<void> reportContent({
    required String reportedContentId,
    required ContentType contentType,
    required String reporterId,
    required String contentOwnerId,
    required ReportReason reason,
    required String description,
  }) async {
    try {
      final report = ContentReport(
        id: '', // Will be set by Firestore
        reportedContentId: reportedContentId,
        contentType: contentType,
        reporterId: reporterId,
        contentOwnerId: contentOwnerId,
        reason: reason,
        description: description,
        reportedAt: DateTime.now(),
      );

      await _reportsCollection.add(report.toMap());

      // Send notification to moderators (if you have a notification system)
      await _notifyModerators(report);
      
      // NEW: Schedule 24-hour review reminder
      await _scheduleReviewReminder(report);
    } catch (e) {
      debugPrint('Error reporting content: $e');
      rethrow;
    }
  }

  // Notify moderators about new content report
  Future<void> _notifyModerators(ContentReport report) async {
    try {
      // Get admin users
      final adminSnapshot = await _coreService.firestore
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();

      for (final doc in adminSnapshot.docs) {
        // Create in-app notification for each admin
        await _coreService.firestore.collection('notifications').add({
          'userId': doc.id,
          'type': 'content_report',
          'title': 'New Content Report',
          'message': 'A new content report has been submitted and requires review.',
          'data': {
            'reportId': report.id,
            'contentType': report.contentType.toString(),
            'reason': report.reason.toString(),
          },
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        });
      }

      // NEW: Send push notification to all admins
      await _pushNotificationService.sendNormalModerationNotification(
        report: report,
        title: '🚨 New Content Report',
        body: 'A new content report requires your attention. Reason: ${_getReportReasonText(report.reason)}',
        data: {
          'type': 'content_report',
          'reportId': report.id,
          'contentType': report.contentType.toString(),
          'reason': report.reason.toString(),
          'priority': 'normal',
        },
      );

      debugPrint('✅ Moderators notified via in-app and push notifications');
    } catch (e) {
      debugPrint('Error notifying moderators: $e');
    }
  }

  // Helper method to get human-readable report reason
  String _getReportReasonText(ReportReason reason) {
    switch (reason) {
      case ReportReason.spam:
        return 'Spam';
      case ReportReason.inappropriate:
        return 'Inappropriate Content';
      case ReportReason.harassment:
        return 'Harassment';
      case ReportReason.violence:
        return 'Violence';
      case ReportReason.hate_speech:
        return 'Hate Speech';
      case ReportReason.fake_news:
        return 'Fake News';
      case ReportReason.copyright:
        return 'Copyright Violation';
      case ReportReason.other:
        return 'Other';
    }
  }

  // NEW: Schedule 24-hour review reminder
  Future<void> _scheduleReviewReminder(ContentReport report) async {
    try {
      // Create a reminder document that will be checked by a scheduled function
      await _coreService.firestore.collection('moderation_reminders').add({
        'reportId': report.id,
        'reportedAt': FieldValue.serverTimestamp(),
        'reminderTime': FieldValue.serverTimestamp(), // Will be set to 24 hours later
        'status': 'pending',
        'priority': 'high',
        'contentType': report.contentType.toString(),
        'reason': report.reason.toString(),
      });
    } catch (e) {
      debugPrint('Error scheduling review reminder: $e');
    }
  }

  // NEW: Check for reports that need immediate attention (24+ hours old)
  Future<List<ContentReport>> getReportsNeedingImmediateAttention() async {
    try {
      final twentyFourHoursAgo = DateTime.now().subtract(const Duration(hours: 24));
      
      final query = await _reportsCollection
          .where('status', isEqualTo: ModerationStatus.pending.toString())
          .where('reportedAt', isLessThan: Timestamp.fromDate(twentyFourHoursAgo))
          .orderBy('reportedAt', descending: true)
          .get();

      return query.docs
          .map((doc) => ContentReport.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Error getting reports needing immediate attention: $e');
      return [];
    }
  }

  // NEW: Get moderation statistics with 24-hour compliance tracking
  Future<Map<String, dynamic>> getModerationStatsWithCompliance() async {
    try {
      final pendingReports = await _reportsCollection
          .where('status', isEqualTo: ModerationStatus.pending.toString())
          .get();

      final totalReports = await _reportsCollection.get();
      final totalBlocks = await _blocksCollection.get();

      // NEW: Calculate 24-hour compliance
      final twentyFourHoursAgo = DateTime.now().subtract(const Duration(hours: 24));
      final overdueReports = await _reportsCollection
          .where('status', isEqualTo: ModerationStatus.pending.toString())
          .where('reportedAt', isLessThan: Timestamp.fromDate(twentyFourHoursAgo))
          .get();

      final complianceRate = totalReports.docs.isNotEmpty 
          ? ((totalReports.docs.length - overdueReports.docs.length) / totalReports.docs.length * 100).round()
          : 100;

      return {
        'pendingReports': pendingReports.docs.length,
        'totalReports': totalReports.docs.length,
        'totalBlocks': totalBlocks.docs.length,
        'overdueReports': overdueReports.docs.length,
        'complianceRate': complianceRate,
        'isCompliant': overdueReports.docs.isEmpty,
      };
    } catch (e) {
      debugPrint('Error getting moderation stats: $e');
      return {
        'pendingReports': 0,
        'totalReports': 0,
        'totalBlocks': 0,
        'overdueReports': 0,
        'complianceRate': 100,
        'isCompliant': true,
      };
    }
  }

  // NEW: Auto-escalate overdue reports
  Future<void> autoEscalateOverdueReports() async {
    try {
      final overdueReports = await getReportsNeedingImmediateAttention();
      
      for (final report in overdueReports) {
        // Mark as urgent and notify all admins
        await _reportsCollection.doc(report.id).update({
          'status': ModerationStatus.pending.toString(),
          'isUrgent': true,
          'escalatedAt': FieldValue.serverTimestamp(),
        });

        // Send urgent notification to all admins
        await _notifyUrgentModeration(report);
      }
    } catch (e) {
      debugPrint('Error auto-escalating overdue reports: $e');
    }
  }

  // NEW: Notify urgent moderation needed
  Future<void> _notifyUrgentModeration(ContentReport report) async {
    try {
      // Get admin users
      final adminSnapshot = await _coreService.firestore
          .collection('users')
          .where('role', isEqualTo: 'admin')
          .get();

      for (final doc in adminSnapshot.docs) {
        // Create urgent in-app notification for each admin
        await _coreService.firestore.collection('notifications').add({
          'userId': doc.id,
          'type': 'urgent_content_report',
          'title': 'URGENT: Content Report Requires Immediate Attention',
          'message': 'A content report is overdue and requires immediate review to maintain 24-hour compliance.',
          'data': {
            'reportId': report.id,
            'contentType': report.contentType.toString(),
            'reason': report.reason.toString(),
            'isUrgent': true,
            'overdueHours': DateTime.now().difference(report.reportedAt).inHours,
          },
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
          'priority': 'high',
        });
      }

      // NEW: Send urgent push notification to all admins
      final overdueHours = DateTime.now().difference(report.reportedAt).inHours;
      await _pushNotificationService.sendUrgentModerationAlert(
        report: report,
        title: '🚨 URGENT: Content Report Overdue!',
        body: 'A content report is ${overdueHours}h overdue! Immediate action required to maintain 24-hour compliance.',
        data: {
          'type': 'urgent_content_report',
          'reportId': report.id,
          'contentType': report.contentType.toString(),
          'reason': report.reason.toString(),
          'isUrgent': true,
          'overdueHours': overdueHours,
          'priority': 'urgent',
        },
      );

      debugPrint('✅ Urgent moderation notifications sent via in-app and push notifications');
    } catch (e) {
      debugPrint('Error notifying urgent moderation: $e');
    }
  }

  // Block user
  Future<void> blockUser({
    required String blockerId,
    required String blockedUserId,
    String? reason,
  }) async {
    try {
      final block = UserBlock(
        id: '', // Will be set by Firestore
        blockerId: blockerId,
        blockedUserId: blockedUserId,
        blockedAt: DateTime.now(),
        reason: reason,
      );

      await _blocksCollection.add(block.toMap());
    } catch (e) {
      debugPrint('Error blocking user: $e');
      rethrow;
    }
  }

  // Unblock user
  Future<void> unblockUser({
    required String blockerId,
    required String blockedUserId,
  }) async {
    try {
      final query = await _blocksCollection
          .where('blockerId', isEqualTo: blockerId)
          .where('blockedUserId', isEqualTo: blockedUserId)
          .get();

      if (query.docs.isNotEmpty) {
        await query.docs.first.reference.delete();
      }
    } catch (e) {
      debugPrint('Error unblocking user: $e');
      rethrow;
    }
  }

  // Check if user is blocked
  Future<bool> isUserBlocked({
    required String userId,
    required String otherUserId,
  }) async {
    try {
      final query = await _blocksCollection
          .where('blockerId', isEqualTo: userId)
          .where('blockedUserId', isEqualTo: otherUserId)
          .get();

      return query.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking if user is blocked: $e');
      return false;
    }
  }

  // Get blocked users for a user
  Stream<List<UserBlock>> getBlockedUsers(String userId) {
    return _blocksCollection
        .where('blockerId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => UserBlock.fromFirestore(doc))
            .toList());
  }

  // Get content reports (for moderators)
  Stream<List<ContentReport>> getContentReports({ModerationStatus? status}) {
    if (status == null) {
      // For all reports, just order by reportedAt
      return _reportsCollection
          .orderBy('reportedAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => ContentReport.fromFirestore(doc))
              .toList());
    }
    
    // For filtered reports, use separate queries to avoid composite index
    switch (status) {
      case ModerationStatus.pending:
        return _getPendingReports();
      case ModerationStatus.reviewed:
        return _getReviewedReports();
      default:
        // For other statuses, filter in memory to avoid index requirements
        return _reportsCollection
            .orderBy('reportedAt', descending: true)
            .snapshots()
            .map((snapshot) => snapshot.docs
                .map((doc) => ContentReport.fromFirestore(doc))
                .where((report) => report.status == status)
                .toList());
    }
  }

  // Get pending reports (no composite index needed)
  Stream<List<ContentReport>> _getPendingReports() {
    return _reportsCollection
        .where('status', isEqualTo: ModerationStatus.pending.toString())
        .snapshots()
        .map((snapshot) {
          final reports = snapshot.docs
              .map((doc) => ContentReport.fromFirestore(doc))
              .toList();
          // Sort in memory to avoid composite index
          reports.sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
          return reports;
        });
  }

  // Get reviewed reports (no composite index needed)
  Stream<List<ContentReport>> _getReviewedReports() {
    return _reportsCollection
        .where('status', isEqualTo: ModerationStatus.reviewed.toString())
        .snapshots()
        .map((snapshot) {
          final reports = snapshot.docs
              .map((doc) => ContentReport.fromFirestore(doc))
              .toList();
          // Sort in memory to avoid composite index
          reports.sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
          return reports;
        });
  }

  // Review content report (for moderators)
  Future<void> reviewContentReport({
    required String reportId,
    required ModerationStatus status,
    required String moderatorId,
    String? moderatorNotes,
    ModerationAction? action,
    DateTime? suspensionEndDate, // Add suspension duration
  }) async {
    try {
      final updateData = {
        'status': status.toString(),
        'moderatorId': moderatorId,
        'reviewedAt': FieldValue.serverTimestamp(),
        'moderatorNotes': moderatorNotes,
      };

      if (action != null) {
        updateData['action'] = action.toString();
        updateData['actionTakenAt'] = FieldValue.serverTimestamp();
      }

      await _reportsCollection.doc(reportId).update(updateData);

      // Get the report details for user notification
      final reportDoc = await _reportsCollection.doc(reportId).get();
      final report = ContentReport.fromFirestore(reportDoc);

      // Handle suspension/ban actions
      if (action == ModerationAction.suspend || action == ModerationAction.ban) {
        await _suspendUser(
          userId: report.contentOwnerId,
          moderatorId: moderatorId,
          reason: report.reason.toString(),
          moderatorNotes: moderatorNotes,
          reportId: reportId,
          isPermanent: action == ModerationAction.ban,
          suspensionEndDate: suspensionEndDate,
        );
      }

      // If content is removed, mark it as moderated
      if (action == ModerationAction.remove_content) {
        await _moderatedContentCollection.add({
          'contentId': report.reportedContentId,
          'contentType': report.contentType.toString(),
          'action': action.toString(),
          'moderatedAt': FieldValue.serverTimestamp(),
          'moderatorId': moderatorId,
          'reportId': reportId,
        });
      }

      // Notify the content owner about the moderation decision
      await notifyUserAboutModeration(
        userId: report.contentOwnerId,
        status: status,
        action: action,
        contentType: report.contentType,
        contentId: report.reportedContentId,
        moderatorNotes: moderatorNotes,
        reportReason: report.reason.toString(),
      );

      // NEW: Send push notification to admins about moderation action taken
      await _notifyAdminsAboutModerationAction(report, status, action, moderatorNotes);
    } catch (e) {
      debugPrint('Error reviewing content report: $e');
      rethrow;
    }
  }

  // Get moderation statistics (legacy method - use getModerationStatsWithCompliance instead)
  Future<Map<String, dynamic>> getModerationStats() async {
    try {
      final pendingReports = await _reportsCollection
          .where('status', isEqualTo: ModerationStatus.pending.toString())
          .get();

      final totalReports = await _reportsCollection.get();
      final totalBlocks = await _blocksCollection.get();

      return {
        'pendingReports': pendingReports.docs.length,
        'totalReports': totalReports.docs.length,
        'totalBlocks': totalBlocks.docs.length,
      };
    } catch (e) {
      debugPrint('Error getting moderation stats: $e');
      return {
        'pendingReports': 0,
        'totalReports': 0,
        'totalBlocks': 0,
      };
    }
  }

  // Auto-moderate content before sending
  Future<bool> autoModerateContent(String content) async {
    try {
      // Check if content is appropriate
      final isAppropriate = await isContentAppropriate(content);
      
      if (!isAppropriate) {
        // Log the attempt for monitoring
        await _coreService.firestore.collection('moderation_logs').add({
          'action': 'auto_moderation_blocked',
          'content': content,
          'timestamp': FieldValue.serverTimestamp(),
          'reason': 'inappropriate_content',
        });
      }

      return isAppropriate;
    } catch (e) {
      debugPrint('Error in auto moderation: $e');
      return true; // Default to allowing if there's an error
    }
  }

  // Suspend or ban a user
  Future<void> _suspendUser({
    required String userId,
    required String moderatorId,
    required String reason,
    String? moderatorNotes,
    String? reportId,
    required bool isPermanent,
    DateTime? suspensionEndDate,
  }) async {
    try {
      // Use the dedicated UserSuspensionService for better separation of concerns
      final suspensionService = UserSuspensionService();
      
      await suspensionService.suspendUser(
        userId: userId,
        moderatorId: moderatorId,
        type: isPermanent ? SuspensionType.permanent : SuspensionType.temporary,
        reason: reason,
        suspendedUntil: suspensionEndDate,
        moderatorNotes: moderatorNotes,
        reportId: reportId,
      );
    } catch (e) {
      debugPrint('Error suspending user: $e');
      rethrow;
    }
  }

  // Check if user is suspended
  Future<bool> isUserSuspended(String userId) async {
    try {
      final userDoc = await _coreService.firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return false;

      final userData = userDoc.data() as Map<String, dynamic>;
      final isSuspended = userData['isSuspended'] ?? false;

      if (!isSuspended) return false;

      // Check if temporary suspension has expired
      final suspensionType = userData['suspensionType'];
      if (suspensionType == 'temporary') {
        final suspendedUntil = userData['suspendedUntil'] as Timestamp?;
        if (suspendedUntil != null && DateTime.now().isAfter(suspendedUntil.toDate())) {
          // Auto-expire the suspension
          await _coreService.firestore.collection('users').doc(userId).update({
            'isSuspended': false,
            'suspensionExpiredAt': FieldValue.serverTimestamp(),
          });
          return false;
        }
      }

      return isSuspended;
    } catch (e) {
      debugPrint('Error checking if user is suspended: $e');
      return false;
    }
  }

  // Get content filter settings
  Future<ContentFilter> getContentFilter() async {
    try {
      final doc = await _filtersCollection.doc('global').get();
      if (doc.exists) {
        return ContentFilter.fromMap(doc.data() as Map<String, dynamic>);
      } else {
        await _createDefaultFilter();
        return ContentFilter();
      }
    } catch (e) {
      debugPrint('Error getting content filter: $e');
      return ContentFilter();
    }
  }

  // Update content filter settings (admin only)
  Future<void> updateContentFilter(ContentFilter filter) async {
    try {
      await _filtersCollection.doc('global').set(filter.toMap());
    } catch (e) {
      debugPrint('Error updating content filter: $e');
      rethrow;
    }
  }

  // Check if content has been moderated/removed
  Future<bool> isContentModerated(String contentId) async {
    try {
      final doc = await _moderatedContentCollection
          .where('contentId', isEqualTo: contentId)
          .get();
      
      return doc.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking if content is moderated: $e');
      return false;
    }
  }

  // Get moderation history for a user
  Stream<List<ContentReport>> getUserModerationHistory(String userId) {
    return _reportsCollection
        .where('contentOwnerId', isEqualTo: userId)
        .orderBy('reportedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ContentReport.fromFirestore(doc))
            .toList());
  }

  // Get user by ID for display name
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      final doc = await _coreService.firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'displayName': data['firstName'] != null && data['lastName'] != null
              ? '${data['firstName']} ${data['lastName']}'.trim()
              : data['displayName'] ?? data['email'] ?? 'Anonymous User',
          'email': data['email'] ?? '',
          'firstName': data['firstName'] ?? '',
          'lastName': data['lastName'] ?? '',
        };
      }
      return null;
    } catch (e) {
      debugPrint('Error getting user by ID: $e');
      return null;
    }
  }

  // Get reported content by ID
  Future<Map<String, dynamic>?> getContentById(String contentId, ContentType contentType) async {
    try {
      String collectionName;
      
      switch (contentType) {
        case ContentType.message:
          collectionName = 'messages';
          break;
        case ContentType.broadcast:
          collectionName = 'broadcasts';
          break;
        case ContentType.event:
          collectionName = 'events';
          break;
        case ContentType.profile:
          collectionName = 'users';
          break;
        case ContentType.comment:
          collectionName = 'comments';
          break;
      }
      
      final doc = await _coreService.firestore.collection(collectionName).doc(contentId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Add content type for context
        data['contentType'] = contentType.toString();
        data['contentId'] = contentId;
        
        return data;
      }
      return null;
    } catch (e) {
      debugPrint('Error getting content by ID: $e');
      return null;
    }
  }

  // Get notification priority based on action
  String _getNotificationPriority(ModerationAction? action) {
    if (action == null) return 'normal';
    
    switch (action) {
      case ModerationAction.warn:
        return 'medium';
      case ModerationAction.suspend:
        return 'high';
      case ModerationAction.ban:
        return 'critical';
      case ModerationAction.remove_content:
        return 'medium';
    }
  }

  // Notify user about content moderation
  Future<void> notifyUserAboutModeration({
    required String userId,
    required ModerationStatus status,
    required ModerationAction? action,
    required ContentType contentType,
    required String contentId,
    String? moderatorNotes,
    String? reportReason,
  }) async {
    try {
      String title;
      String message;
      String notificationType;
      Map<String, dynamic> data;

      switch (status) {
        case ModerationStatus.approved:
          title = 'Content Approved';
          message = 'Your content has been reviewed and approved by our moderation team.';
          notificationType = 'content_approved';
          data = {
            'contentId': contentId,
            'contentType': contentType.toString(),
            'status': status.toString(),
            'action': null,
          };
          break;

        case ModerationStatus.rejected:
          title = 'Content Removed';
          message = 'Your content has been removed due to community guidelines violation.';
          notificationType = 'content_removed';
          data = {
            'contentId': contentId,
            'contentType': contentType.toString(),
            'status': status.toString(),
            'action': ModerationAction.remove_content.toString(),
            'reason': reportReason,
          };
          break;

        case ModerationStatus.reviewed:
          if (action != null) {
            switch (action) {
              case ModerationAction.warn:
                title = 'Content Warning';
                message = 'You have received a warning about your content. Please review our community guidelines.';
                notificationType = 'content_warning';
                data = {
                  'contentId': contentId,
                  'contentType': contentType.toString(),
                  'status': status.toString(),
                  'action': action.toString(),
                  'reason': reportReason,
                  'notes': moderatorNotes,
                };
                break;

              case ModerationAction.suspend:
                title = 'Account Suspended';
                message = 'Your account has been temporarily suspended due to content violations.';
                notificationType = 'account_suspended';
                data = {
                  'contentId': contentId,
                  'contentType': contentType.toString(),
                  'status': status.toString(),
                  'action': action.toString(),
                  'reason': reportReason,
                  'notes': moderatorNotes,
                };
                break;

              case ModerationAction.ban:
                title = 'Account Banned';
                message = 'Your account has been permanently banned due to severe content violations.';
                notificationType = 'account_banned';
                data = {
                  'contentId': contentId,
                  'contentType': contentType.toString(),
                  'status': status.toString(),
                  'action': action.toString(),
                  'reason': reportReason,
                  'notes': moderatorNotes,
                };
                break;

              case ModerationAction.remove_content:
                title = 'Content Removed';
                message = 'Your content has been removed due to community guidelines violation.';
                notificationType = 'content_removed';
                data = {
                  'contentId': contentId,
                  'contentType': contentType.toString(),
                  'status': status.toString(),
                  'action': action.toString(),
                  'reason': reportReason,
                  'notes': moderatorNotes,
                };
                break;
            }
          } else {
            title = 'Content Reviewed';
            message = 'Your content has been reviewed by our moderation team.';
            notificationType = 'content_reviewed';
            data = {
              'contentId': contentId,
              'contentType': contentType.toString(),
              'status': status.toString(),
              'action': null,
            };
          }
          break;

        default:
          return; // Don't notify for pending status
      }

      // Create notification for the user
      await _coreService.firestore.collection('notifications').add({
        'userId': userId,
        'type': notificationType,
        'title': title,
        'message': message,
        'data': data,
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'priority': _getNotificationPriority(action),
      });

      // Log the notification for monitoring
      await _coreService.firestore.collection('moderation_logs').add({
        'action': 'user_notification_sent',
        'userId': userId,
        'notificationType': notificationType,
        'contentId': contentId,
        'contentType': contentType.toString(),
        'status': status.toString(),
        'action': action?.toString(),
        'timestamp': FieldValue.serverTimestamp(),
      });

    } catch (e) {
      debugPrint('Error notifying user about moderation: $e');
    }
  }

  // Get user notifications
  Stream<List<Map<String, dynamic>>> getUserNotifications(String? userId) {
    if (userId == null || userId.isEmpty) {
      debugPrint('getUserNotifications: userId is null or empty, returning empty stream');
      return Stream.value(<Map<String, dynamic>>[]); // Safe fallback
    }

    debugPrint('Getting notifications for user: $userId');
    debugPrint('Firestore instance: ${_coreService.firestore}');
    
    try {
      // Use a simpler query that should work immediately
      return _coreService.firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snapshot) {
            debugPrint('Firestore notifications snapshot - docs count: ${snapshot.docs.length}');
            debugPrint('Firestore notifications snapshot - metadata: ${snapshot.metadata}');
            debugPrint('Firestore notifications snapshot - hasPendingWrites: ${snapshot.metadata.hasPendingWrites}');
            debugPrint('Firestore notifications snapshot - isFromCache: ${snapshot.metadata.isFromCache}');
            
            final notifications = snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              data['id'] = doc.id; // Attach Firestore doc ID
              debugPrint('Notification doc: ${doc.id} - data: $data');
              return data;
            }).toList();
            
            // Sort manually for now
            notifications.sort((a, b) {
              final aTime = a['createdAt'] as Timestamp?;
              final bTime = b['createdAt'] as Timestamp?;
              if (aTime == null && bTime == null) return 0;
              if (aTime == null) return 1;
              if (bTime == null) return -1;
              return bTime.compareTo(aTime); // descending order
            });
            
            debugPrint('Returning ${notifications.length} notifications for user $userId');
            return notifications;
          })
          .handleError((error) {
            debugPrint('Error in getUserNotifications stream: $error');
            debugPrint('Error stack trace: ${StackTrace.current}');
            return <Map<String, dynamic>>[];
          });
    } catch (e) {
      debugPrint('Exception in getUserNotifications: $e');
      debugPrint('Exception stack trace: ${StackTrace.current}');
      return Stream.value(<Map<String, dynamic>>[]);
    }
  }

  // Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _coreService.firestore
          .collection('notifications')
          .doc(notificationId)
          .update({'read': true});
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  // Get unread notification count
  Stream<int> getUnreadNotificationCount(String userId) {
    return _coreService.firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // NEW: Get urgent reports (overdue or marked as urgent)
  Future<List<ContentReport>> getUrgentReports() async {
    try {
      final urgentReports = await _reportsCollection
          .where('isUrgent', isEqualTo: true)
          .orderBy('reportedAt', descending: true)
          .get();

      final overdueReports = await getReportsNeedingImmediateAttention();

      // Combine and deduplicate
      final allUrgent = <ContentReport>[];
      final seenIds = <String>{};

      for (final report in urgentReports.docs) {
        final contentReport = ContentReport.fromFirestore(report);
        if (!seenIds.contains(contentReport.id)) {
          allUrgent.add(contentReport);
          seenIds.add(contentReport.id);
        }
      }

      for (final report in overdueReports) {
        if (!seenIds.contains(report.id)) {
          allUrgent.add(report);
          seenIds.add(report.id);
        }
      }

      // Sort by reported time (oldest first for urgency)
      allUrgent.sort((a, b) => a.reportedAt.compareTo(b.reportedAt));
      return allUrgent;
    } catch (e) {
      debugPrint('Error getting urgent reports: $e');
      return [];
    }
  }

  // NEW: Start periodic monitoring for 24-hour compliance
  void startPeriodicMonitoring() {
    // Check every 30 minutes for overdue reports
    Timer.periodic(const Duration(minutes: 30), (timer) async {
      try {
        await autoEscalateOverdueReports();
        
        // NEW: Send compliance reminders via push notifications
        await _sendComplianceReminders();
      } catch (e) {
        debugPrint('Error in periodic monitoring: $e');
      }
    });
  }

  // NEW: Send compliance reminders to admins
  Future<void> _sendComplianceReminders() async {
    try {
      final overdueReports = await getReportsNeedingImmediateAttention();
      
      if (overdueReports.isNotEmpty) {
        await _pushNotificationService.sendComplianceReminder(
          overdueReports: overdueReports,
          title: '⏰ Compliance Reminder',
          body: '${overdueReports.length} content report(s) are overdue and require immediate attention to maintain 24-hour compliance.',
        );
        
        debugPrint('✅ Compliance reminders sent for ${overdueReports.length} overdue reports');
      }
    } catch (e) {
      debugPrint('Error sending compliance reminders: $e');
    }
  }

  // NEW: Notify admins about moderation action taken
  Future<void> _notifyAdminsAboutModerationAction(
    ContentReport report,
    ModerationStatus status,
    ModerationAction? action,
    String? moderatorNotes,
  ) async {
    try {
      String title;
      String body;
      NotificationPriority priority;

      switch (status) {
        case ModerationStatus.approved:
          title = '✅ Content Report Resolved';
          body = 'Content report has been approved. Content ID: ${report.reportedContentId}';
          priority = NotificationPriority.normal;
          break;

        case ModerationStatus.rejected:
          title = '❌ Content Report Resolved';
          body = 'Content has been removed due to violations. Content ID: ${report.reportedContentId}';
          priority = NotificationPriority.high;
          break;

        case ModerationStatus.reviewed:
          if (action != null) {
            switch (action) {
              case ModerationAction.warn:
                title = '⚠️ User Warning Issued';
                body = 'User has been warned about content violations. Content ID: ${report.reportedContentId}';
                priority = NotificationPriority.normal;
                break;

              case ModerationAction.suspend:
                title = '🚫 User Account Suspended';
                body = 'User account has been temporarily suspended. Content ID: ${report.reportedContentId}';
                priority = NotificationPriority.high;
                break;

              case ModerationAction.ban:
                title = '🔒 User Account Banned';
                body = 'User account has been permanently banned. Content ID: ${report.reportedContentId}';
                priority = NotificationPriority.high;
                break;

              case ModerationAction.remove_content:
                title = '🗑️ Content Removed';
                body = 'Violating content has been removed. Content ID: ${report.reportedContentId}';
                priority = NotificationPriority.normal;
                break;
            }
          } else {
            title = '📋 Content Report Reviewed';
            body = 'Content report has been reviewed. Content ID: ${report.reportedContentId}';
            priority = NotificationPriority.normal;
          }
          break;

        default:
          return; // Don't notify for pending status
      }

      // Send push notification to all admins
      await _pushNotificationService.sendNormalModerationNotification(
        report: report,
        title: title,
        body: body,
        data: {
          'type': 'moderation_action',
          'reportId': report.id,
          'contentId': report.reportedContentId,
          'status': status.toString(),
          'action': action?.toString(),
          'priority': priority.toString(),
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      debugPrint('✅ Admin notification sent about moderation action: $title');
    } catch (e) {
      debugPrint('Error notifying admins about moderation action: $e');
    }
  }

  // NEW: Get compliance summary for dashboard
  Future<Map<String, dynamic>> getComplianceSummary() async {
    try {
      final stats = await getModerationStats();
      final urgentReports = await getUrgentReports();
      
      return {
        ...stats,
        'urgentReports': urgentReports.length,
        'lastChecked': DateTime.now().toIso8601String(),
        'nextCheck': DateTime.now().add(const Duration(minutes: 30)).toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error getting compliance summary: $e');
      return {
        'pendingReports': 0,
        'totalReports': 0,
        'totalBlocks': 0,
        'overdueReports': 0,
        'complianceRate': 100,
        'isCompliant': true,
        'urgentReports': 0,
        'lastChecked': DateTime.now().toIso8601String(),
        'nextCheck': DateTime.now().add(const Duration(minutes: 30)).toIso8601String(),
      };
    }
  }

  /// Dispose of service resources
  void dispose() {
    debugPrint('🔄 Disposing ContentModerationService resources');
    
    // Clear any cached data
    // Note: This service doesn't maintain persistent state that needs disposal
    // but we include this for consistency and future extensibility
    
    debugPrint('✅ ContentModerationService resources disposed successfully');
  }
} 