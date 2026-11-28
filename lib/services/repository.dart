
import '../models/app_notification.dart';
import '../models/report.dart';
import 'matching.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
  });
}

/// A user-friendly error that screens can show directly.
class RepoException implements Exception {
  final String message;

  RepoException(this.message);

  @override
  String toString() => message;
}

class CreateResult {
  final String reportId;
  final List<MatchResult> matches;
  final int notified;

  const CreateResult(this.reportId, this.matches, this.notified);
}

/// Every screen talks ONLY to this interface.
/// FirebaseRepository and DemoRepository implement it.
abstract class Repository {
  bool get isDemo;

  // --- Authentication ---
  Stream<AppUser?> authChanges();
  AppUser? get currentUser;
  Future<void> signUp(String name, String email, String password, {String role = 'Student'});
  Future<void> signIn(String email, String password);
  Future<void> signOut();

  // --- Reports ---
  Stream<List<Report>> watchReports();
  Stream<Report?> watchReport(String id);
  Future<CreateResult> createReport(
      Report draft, {
        String privateDetail = '',
      });
  Future<void> updateStatus(String reportId, String newStatus);
  Future<List<MatchResult>> findMatchesFor(Report report);
  Future<String?> getPrivateDetail(String reportId);

  // --- Notifications ---
  Stream<List<AppNotification>> watchNotifications();
  Future<void> markRead(String notificationId);
  Future<void> markAllRead(List<String> notificationIds);

  // --- Handover requests ---

  /// Sends a request to the owner of a report.
  Future<void> sendHandoverRequest(Report target, String message);

  /// Watches incoming handover requests for a specific report.
  Stream<List<AppNotification>> watchHandoverRequests(String reportId);

  /// Accepts or declines an incoming handover request.
  /// The requester will receive a response notification.
  Future<void> respondToHandoverRequest(
      AppNotification request,
      bool accepted,
      );
}
