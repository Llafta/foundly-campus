class NotificationType {
  static const match = 'MATCH';
  // Retained for displaying historical read-only notifications only.
  static const claim = 'CLAIM';
  // Retained for existing historical responses; claims now use claims/{id}.
  static const response = 'RESPONSE';
  static const claimNew = 'CLAIM_NEW';
}

class ClaimStatus {
  static const pending = 'PENDING';
  static const accepted = 'ACCEPTED';
  static const declined = 'DECLINED';
  static const submitted = 'SUBMITTED';
  static const verified = 'VERIFIED';
  static const rejected = 'REJECTED';
  static const scanned = 'SCANNED';
  static const completed = 'COMPLETED';
}

class AppNotification {
  final String id;
  final String recipientUid;
  final String fromUid;
  final String fromName;
  final String fromEmail;
  final String type;
  final String title;
  final String body;
  final String reportId;
  final String otherReportId;
  final int score;
  final bool read;
  final DateTime createdAt;

  // Digunakan khusus untuk CLAIM.
  final String claimStatus;

  const AppNotification({
    required this.id,
    required this.recipientUid,
    required this.fromUid,
    required this.fromName,
    required this.fromEmail,
    required this.type,
    required this.title,
    required this.body,
    required this.reportId,
    required this.otherReportId,
    required this.score,
    required this.read,
    required this.createdAt,
    this.claimStatus = ClaimStatus.pending,
  });

  AppNotification asRead() => AppNotification(
        id: id,
        recipientUid: recipientUid,
        fromUid: fromUid,
        fromName: fromName,
        fromEmail: fromEmail,
        type: type,
        title: title,
        body: body,
        reportId: reportId,
        otherReportId: otherReportId,
        score: score,
        read: true,
        createdAt: createdAt,
        claimStatus: claimStatus,
      );
}
