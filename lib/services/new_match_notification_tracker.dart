import '../models/app_notification.dart';

/// Filters out notifications already present when the feed listener starts and
/// prevents later stream snapshots from repeating the same match alert.
class NewMatchNotificationTracker {
  final Set<String> _seenIds = {};
  bool _initialized = false;

  List<AppNotification> observe(List<AppNotification> notifications) {
    if (!_initialized) {
      _seenIds.addAll(notifications.map((notification) => notification.id));
      _initialized = true;
      return const [];
    }

    return notifications
        .where((notification) =>
            notification.type == NotificationType.match &&
            _seenIds.add(notification.id))
        .toList();
  }
}
