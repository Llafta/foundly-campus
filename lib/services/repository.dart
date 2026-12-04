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
  Future<void> signUp(String name, String email, String password,
      {String role = 'Student'});
  Future<void> signIn(String email, String password);
  Future<void> signOut();

  // --- Reports ---
  Stream<List<Report>> watchReports();
  Stream<Report?> watchReport(String id);
  Future<CreateResult> createReport(
    Report draft, {
    String privateDetail = '',
    List<String> verificationQuestions = const [],
    List<String> verificationAnswers = const [],
  });
  Future<void> updateStatus(String reportId, String newStatus);
  Future<List<MatchResult>> findMatchesFor(Report report);
  Future<String?> getPrivateDetail(String reportId);
  Future<List<String>> getVerificationQuestions(String reportId);
  Future<List<String>> getVerificationAnswers(String reportId);
  Future<void> saveVerificationQuestions(
      String reportId, List<String> questions, List<String> answers);
  Stream<List<OwnershipClaim>> watchClaims(String reportId);
  Future<String> submitClaim(
      Report report, List<String> answers, String dropPointId);
  Future<void> reviewClaim(String claimId, bool accepted, int score);
  Future<String> getHandoverToken(String claimId);
  Future<void> scanHandoverToken(String claimId, String token);
  Future<void> completeHandover(String claimId);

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

class OwnershipClaim {
  final String id, reportId, claimantUid, claimantName, dropPointId, status;
  final List<String> answers;
  final int score;
  final DateTime createdAt;
  const OwnershipClaim(
      {required this.id,
      required this.reportId,
      required this.claimantUid,
      required this.claimantName,
      required this.dropPointId,
      required this.status,
      required this.answers,
      required this.score,
      required this.createdAt});
}
