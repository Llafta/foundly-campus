import 'dart:async';
import 'dart:math';

import '../models/app_notification.dart';
import '../models/report.dart';
import 'matching.dart';
import 'repository.dart';

class _Account {
  final String uid, name, email, password;

  const _Account(this.uid, this.name, this.email, this.password);
}

/// In-memory DEMO MODE. No Firebase, no internet.
/// Data is lost when the app closes and is NOT shared between devices.
class DemoRepository implements Repository {
  final _changes = StreamController<void>.broadcast();
  final Map<String, _Account> _accounts = {};
  final List<Report> _reports = [];
  final Map<String, String> _private = {};
  final Map<String, List<String>> _verification = {};
  final Map<String, OwnershipClaim> _claims = {};
  final Map<String, String> _tokens = {};
  final Set<String> _scanned = {};
  final Map<String, AppNotification> _notifs = {};

  AppUser? _user;
  int _seq = 0;

  DemoRepository() {
    for (final n in ['Alafta', 'Maha', 'Rayhan']) {
      final email = '${n.toLowerCase()}@demo.test';
      _accounts[email] = _Account(
        'demo_${n.toLowerCase()}',
        n,
        email,
        'demo1234',
      );
    }

    _seed(
      'demo_rayhan',
      'Rayhan',
      ReportType.found,
      'Keys',
      'Keys with blue keychain',
      'Found on a table, three keys.',
      'Library',
      'Kept at the library front desk.',
    );

    _seed(
      'demo_maha',
      'Maha',
      ReportType.lost,
      'Wallet / Cards',
      'Black leather wallet',
      'Contains student card.',
      'Cafeteria',
      '',
    );
  }

  void _seed(
    String uid,
    String name,
    String type,
    String cat,
    String title,
    String desc,
    String loc,
    String note,
  ) {
    final now = DateTime.now();

    _reports.add(
      Report(
        id: 'demo_${++_seq}',
        type: type,
        ownerUid: uid,
        ownerName: name,
        category: cat,
        title: title,
        description: desc,
        location: loc,
        eventTime: now.subtract(const Duration(hours: 3)),
        status: ReportStatus.open,
        handoverNote: note,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
    );
  }

  void _emit() => _changes.add(null);

  /// Emits the current value on listen, then again after every change.
  Stream<T> _watch<T>(T Function() read) {
    late StreamController<T> c;
    StreamSubscription<void>? sub;

    c = StreamController<T>(
      onListen: () {
        c.add(read());
        sub = _changes.stream.listen((_) => c.add(read()));
      },
      onCancel: () => sub?.cancel(),
    );

    return c.stream;
  }

  @override
  bool get isDemo => true;

  // ---------------- Authentication ----------------

  @override
  Stream<AppUser?> authChanges() => _watch<AppUser?>(() => _user);

  @override
  AppUser? get currentUser => _user;

  @override
  Future<void> signUp(String name, String email, String password,
      {String role = 'Student'}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final e = email.trim().toLowerCase();

    if (_accounts.containsKey(e)) {
      throw RepoException('An account with this email already exists.');
    }

    if (password.length < 6) {
      throw RepoException('Password is too weak (use at least 6 characters).');
    }

    final a = _Account('demo_u${++_seq}', name.trim(), e, password);

    _accounts[e] = a;
    _user = AppUser(uid: a.uid, name: a.name, email: a.email);

    _emit();
  }

  @override
  Future<void> signIn(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final a = _accounts[email.trim().toLowerCase()];

    if (a == null || a.password != password) {
      throw RepoException('Wrong email or password.');
    }

    _user = AppUser(uid: a.uid, name: a.name, email: a.email);

    _emit();
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    throw RepoException(
      'Password reset is unavailable in demo mode. Create a new local demo account or use a seeded demo account.',
    );
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _emit();
  }

  // ---------------- Reports ----------------

  List<Report> _sortedReports() {
    final l = List<Report>.from(_reports)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return l;
  }

  @override
  Stream<List<Report>> watchReports() => _watch<List<Report>>(_sortedReports);

  @override
  Stream<Report?> watchReport(String id) => _watch<Report?>(() {
        for (final r in _reports) {
          if (r.id == id) return r;
        }
        return null;
      });

  @override
  Future<CreateResult> createReport(
    Report r, {
    String privateDetail = '',
    List<String> verificationQuestions = const [],
    List<String> verificationAnswers = const [],
  }) async {
    final u = _user;

    if (u == null) {
      throw RepoException('Please sign in first.');
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));

    final saved = Report(
      id: 'demo_${++_seq}',
      type: r.type,
      ownerUid: u.uid,
      ownerName: u.name,
      category: r.category,
      title: r.title.trim(),
      description: r.description.trim(),
      location: r.location,
      eventTime: r.eventTime,
      status: ReportStatus.open,
      handoverNote: r.handoverNote.trim(),
      createdAt: DateTime.now(),
      lat: r.lat,
      lng: r.lng,
      imageLabels: r.imageLabels,
      photoThumb: r.photoThumb,
    );

    _reports.add(saved);

    if (privateDetail.trim().isNotEmpty) {
      _private[saved.id] = privateDetail.trim();
    }
    if (saved.type == ReportType.found &&
        verificationQuestions.length == 3 &&
        verificationAnswers.length == 3) {
      _verification[saved.id] = [
        ...verificationQuestions,
        ...verificationAnswers.map((e) => e.trim().toLowerCase())
      ];
    }

    final matches = Matcher.findMatches(saved, _reports);
    var notified = 0;

    for (final m in matches) {
      final lostId = saved.isLost ? saved.id : m.report.id;
      final foundId = saved.isLost ? m.report.id : saved.id;
      final nid = '${m.report.ownerUid}_${lostId}_$foundId';

      if (_notifs.containsKey(nid)) continue;

      _notifs[nid] = AppNotification(
        id: nid,
        recipientUid: m.report.ownerUid,
        fromUid: u.uid,
        fromName: '',
        fromEmail: '',
        type: NotificationType.match,
        title: 'Possible match for your ${m.report.type} report',
        body:
            'A new ${saved.type} report "${saved.title}" at ${saved.location} may match '
            '"${m.report.title}" (score ${m.score}/100). This is only a candidate - '
            'verify ownership before any handover.',
        reportId: m.report.id,
        otherReportId: saved.id,
        score: m.score,
        read: false,
        createdAt: DateTime.now(),
      );

      notified++;
    }

    _emit();

    return CreateResult(saved.id, matches, notified);
  }

  @override
  Future<void> updateStatus(String reportId, String newStatus) async {
    final i = _reports.indexWhere((r) => r.id == reportId);

    if (i < 0) {
      throw RepoException('Report not found.');
    }

    final r = _reports[i];

    if (r.ownerUid != _user?.uid) {
      throw RepoException('Only the owner can change the status.');
    }

    if (newStatus == ReportStatus.resolved) {
      throw RepoException(
          'Complete an approved QR handover to resolve this report.');
    }
    if (newStatus == ReportStatus.matched) {
      throw RepoException('Verify an ownership claim to match this report.');
    }
    if (newStatus == ReportStatus.open &&
        r.status == ReportStatus.matched &&
        r.activeClaimId.isNotEmpty) {
      throw RepoException(
          'This report cannot be reopened while a verified claim is active.');
    }

    if (!ReportStatus.canMove(r.status, newStatus)) {
      throw RepoException(
        'Cannot change status from ${r.status} to $newStatus.',
      );
    }
    _reports[i] = r.withStatus(newStatus);

    _emit();
  }

  @override
  Future<List<MatchResult>> findMatchesFor(Report r) async {
    return Matcher.findMatches(r, _reports);
  }

  @override
  Future<String?> getPrivateDetail(String reportId) async {
    final i = _reports.indexWhere((r) => r.id == reportId);

    if (i < 0 || _reports[i].ownerUid != _user?.uid) {
      return null;
    }

    return _private[reportId];
  }

  @override
  Future<List<String>> getVerificationQuestions(String reportId) async {
    if (_user == null) return const [];
    if (_reports.every((r) => r.id != reportId || r.type != ReportType.found)) {
      return const [];
    }
    return (_verification[reportId] ?? const []).take(3).toList();
  }

  @override
  Future<List<String>> getVerificationAnswers(String reportId) async {
    if (_reports.every((r) => r.id != reportId || r.ownerUid != _user?.uid)) {
      return const [];
    }
    return (_verification[reportId] ?? const []).skip(3).toList();
  }

  @override
  Future<void> saveVerificationQuestions(
      String reportId, List<String> questions, List<String> answers) async {
    final report = _reports.firstWhere((r) => r.id == reportId,
        orElse: () => throw RepoException('Report not found.'));
    if (report.ownerUid != _user?.uid ||
        report.type != ReportType.found ||
        questions.length != 3 ||
        answers.length != 3 ||
        [...questions, ...answers].any((v) => v.trim().isEmpty)) {
      throw RepoException(
          'Add three private questions and answers to your found report.');
    }
    _verification[reportId] = [
      ...questions.map((e) => e.trim()),
      ...answers.map((e) => e.trim().toLowerCase())
    ];
    _emit();
  }

  @override
  Stream<List<OwnershipClaim>> watchClaims(String reportId) =>
      _watch(() => _claims.values
          .where((c) =>
              c.reportId == reportId &&
              (_reports.any(
                      (r) => r.id == reportId && r.ownerUid == _user?.uid) ||
                  c.claimantUid == _user?.uid))
          .toList());

  @override
  Future<String> submitClaim(
      Report report, List<String> answers, String dropPointId) async {
    final u = _user;
    final reportIndex = _reports.indexWhere((r) => r.id == report.id);
    if (u == null || reportIndex < 0) {
      throw RepoException('This claim cannot be submitted.');
    }
    final currentReport = _reports[reportIndex];
    if (currentReport.ownerUid == u.uid) {
      throw RepoException('You cannot claim your own report.');
    }
    if (currentReport.type != ReportType.found ||
        currentReport.status != ReportStatus.open) {
      throw RepoException('Only open found reports can be claimed.');
    }
    if (answers.length != 3 ||
        answers.any(
            (answer) => answer.trim().isEmpty || answer.trim().length > 100) ||
        !const {'security', 'library', 'reception'}.contains(dropPointId)) {
      throw RepoException(
          'Add three answers and choose a safe handover point.');
    }
    final id = '${report.id}_${u.uid}';
    if (_claims.containsKey(id)) {
      throw RepoException('You already submitted a claim.');
    }
    final keys = _verification[currentReport.id];
    if (keys == null || keys.length < 6 || answers.length != 3) {
      throw RepoException(
          'The owner has not added verification questions yet.');
    }
    _claims[id] = OwnershipClaim(
        id: id,
        reportId: currentReport.id,
        claimantUid: u.uid,
        claimantName: u.name,
        dropPointId: dropPointId,
        status: ClaimStatus.submitted,
        answers: answers,
        score: 0,
        createdAt: DateTime.now());
    final notificationId = '${currentReport.ownerUid}_claim_new_$id';
    _notifs[notificationId] = AppNotification(
      id: notificationId,
      recipientUid: currentReport.ownerUid,
      fromUid: u.uid,
      fromName: u.name,
      fromEmail: '',
      type: NotificationType.claimNew,
      title: 'Ownership claim received',
      body: 'Open your found report to review the private answers.',
      reportId: currentReport.id,
      otherReportId: id,
      score: 0,
      read: false,
      createdAt: DateTime.now(),
    );
    _emit();
    return id;
  }

  @override
  Future<void> reviewClaim(String claimId, bool accepted, int score) async {
    final old = _claims[claimId];
    final reportIndex =
        old == null ? -1 : _reports.indexWhere((r) => r.id == old.reportId);
    if (old == null ||
        reportIndex < 0 ||
        _reports[reportIndex].ownerUid != _user?.uid ||
        old.status != ClaimStatus.submitted ||
        score < 0 ||
        score > 3 ||
        (accepted &&
            (_reports[reportIndex].type != ReportType.found ||
                _reports[reportIndex].status != ReportStatus.open ||
                _reports[reportIndex].activeClaimId.isNotEmpty))) {
      throw RepoException('This claim can no longer be reviewed.');
    }

    // Validate the report and claim before mutating either. Keeping both
    // assignments synchronous prevents a failed acceptance from leaving a
    // claim VERIFIED while its report remains OPEN or belongs to another claim.
    final updatedClaim = OwnershipClaim(
        id: old.id,
        reportId: old.reportId,
        claimantUid: old.claimantUid,
        claimantName: old.claimantName,
        dropPointId: old.dropPointId,
        status: accepted ? ClaimStatus.verified : ClaimStatus.rejected,
        answers: old.answers,
        score: score,
        createdAt: old.createdAt);
    final updatedReport = accepted
        ? _reports[reportIndex].withVerifiedClaim(claimId)
        : _reports[reportIndex];

    _claims[claimId] = updatedClaim;
    _reports[reportIndex] = updatedReport;
    _emit();
  }

  @override
  Future<String> getHandoverToken(String claimId) async {
    final claim = _claims[claimId];
    if (claim == null ||
        claim.status != ClaimStatus.verified ||
        _reports.every((r) =>
            r.id != claim.reportId ||
            r.ownerUid != _user?.uid ||
            r.activeClaimId != claimId)) {
      throw RepoException('Verify the claim before preparing handover.');
    }
    final existing = _tokens[claimId];
    if (existing != null) return existing;
    final token = List.generate(
            24,
            (_) =>
                Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
    _tokens[claimId] = token;
    return token;
  }

  @override
  Future<void> scanHandoverToken(String claimId, String token) async {
    final claim = _claims[claimId];
    if (claim == null ||
        claim.claimantUid != _user?.uid ||
        claim.status != ClaimStatus.verified ||
        _tokens[claimId] != token ||
        _reports.every(
            (r) => r.id != claim.reportId || r.activeClaimId != claimId)) {
      throw RepoException('This QR is invalid or expired.');
    }
    _scanned.add(claimId);
    _claims[claimId] = OwnershipClaim(
        id: claim.id,
        reportId: claim.reportId,
        claimantUid: claim.claimantUid,
        claimantName: claim.claimantName,
        dropPointId: claim.dropPointId,
        status: ClaimStatus.scanned,
        answers: claim.answers,
        score: claim.score,
        createdAt: claim.createdAt);
    _emit();
  }

  @override
  Future<void> completeHandover(String claimId) async {
    final claim = _claims[claimId];
    if (claim == null ||
        claim.status != ClaimStatus.scanned ||
        _reports.every((r) =>
            r.id != claim.reportId ||
            r.ownerUid != _user?.uid ||
            r.activeClaimId != claimId) ||
        !_scanned.contains(claimId)) {
      throw RepoException('Scan the one-time QR before confirming.');
    }
    _claims[claimId] = OwnershipClaim(
        id: claim.id,
        reportId: claim.reportId,
        claimantUid: claim.claimantUid,
        claimantName: claim.claimantName,
        dropPointId: claim.dropPointId,
        status: ClaimStatus.completed,
        answers: claim.answers,
        score: claim.score,
        createdAt: claim.createdAt);
    final reportIndex = _reports.indexWhere((r) => r.id == claim.reportId);
    _reports[reportIndex] =
        _reports[reportIndex].withStatus(ReportStatus.resolved);
    _tokens.remove(claimId);
    _emit();
  }

  // ---------------- Notifications ----------------

  @override
  Stream<List<AppNotification>> watchNotifications() {
    return _watch<List<AppNotification>>(() {
      final uid = _user?.uid;

      final l = _notifs.values.where((n) => n.recipientUid == uid).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return l;
    });
  }

  @override
  Future<void> markRead(String id) async {
    final n = _notifs[id];

    if (n != null && n.recipientUid == _user?.uid) {
      _notifs[id] = n.asRead();
      _emit();
    }
  }

  @override
  Future<void> markAllRead(List<String> ids) async {
    for (final id in ids) {
      await markRead(id);
    }
  }
}
