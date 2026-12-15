import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/models/app_notification.dart';
import 'package:foundly_campus/services/new_match_notification_tracker.dart';

AppNotification _notification(String id, String type) => AppNotification(
      id: id,
      recipientUid: 'owner',
      fromUid: 'sender',
      fromName: 'Sender',
      fromEmail: '',
      type: type,
      title: 'Possible match',
      body: 'A new item may match your report.',
      reportId: 'report',
      otherReportId: 'other',
      score: 80,
      read: false,
      createdAt: DateTime.utc(2026),
    );

void main() {
  test('existing notifications are not treated as newly received', () {
    final tracker = NewMatchNotificationTracker();

    expect(
      tracker.observe([_notification('old-match', NotificationType.match)]),
      isEmpty,
    );
  });

  test('only unseen match notifications are returned once', () {
    final tracker = NewMatchNotificationTracker();
    final oldMatch = _notification('old-match', NotificationType.match);
    final newMatch = _notification('new-match', NotificationType.match);
    tracker.observe([oldMatch]);

    expect(tracker.observe([newMatch, oldMatch]), [newMatch]);
    expect(tracker.observe([newMatch, oldMatch]), isEmpty);
    expect(
      tracker.observe([_notification('claim', NotificationType.claimNew)]),
      isEmpty,
    );
  });
}
