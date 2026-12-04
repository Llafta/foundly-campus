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

    if (!ReportStatus.canMove(r.status, newStatus)) {
      throw RepoException(
        'Cannot change status from ${r.status} to $newStatus.',
      );
    }
    if (newStatus == ReportStatus.resolved) {
      throw RepoException(
          'Complete an approved QR handover to resolve this report.');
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
    if (_reports.every((r) => r.id != reportId || r.ownerUid != _user?.uid))
      return const [];
    return (_verification[reportId] ?? const []).take(3).toList();
  }

  @override
  Future<List<String>> getVerificationAnswers(String reportId) async {
    if (_reports.every((r) => r.id != reportId || r.ownerUid != _user?.uid))
      return const [];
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
        [...questions, ...answers].any((v) => v.trim().isEmpty))
      throw RepoException(
          'Add three private questions and answers to your found report.');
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
    if (u == null || report.ownerUid == u.uid)
      throw RepoException('You cannot claim your own report.');
    final id = '${report.id}_${u.uid}';
    if (_claims.containsKey(id))
      throw RepoException('You already submitted a claim.');
    final keys = _verification[report.id];
    if (keys == null || keys.length < 6 || answers.length != 3)
      throw RepoException(
          'The owner has not added verification questions yet.');
    _claims[id] = OwnershipClaim(
        id: id,
        reportId: report.id,
        claimantUid: u.uid,
        claimantName: u.name,
        dropPointId: dropPointId,
        status: ClaimStatus.submitted,
        answers: answers,
        score: 0,
        createdAt: DateTime.now());
    final notificationId = '${report.ownerUid}_claim_new_$id';
    _notifs[notificationId] = AppNotification(
      id: notificationId,
      recipientUid: report.ownerUid,
      fromUid: u.uid,
      fromName: u.name,
      fromEmail: '',
      type: NotificationType.claimNew,
      title: 'Ownership claim received',
      body: 'Open your found report to review the private answers.',
      reportId: report.id,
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
    if (old == null ||
        _reports
            .every((r) => r.id != old.reportId || r.ownerUid != _user?.uid) ||
        old.status != ClaimStatus.submitted)
      throw RepoException('This claim can no longer be reviewed.');
    _claims[claimId] = OwnershipClaim(
        id: old.id,
        reportId: old.reportId,
        claimantUid: old.claimantUid,
        claimantName: old.claimantName,
        dropPointId: old.dropPointId,
        status: accepted ? ClaimStatus.verified : ClaimStatus.rejected,
        answers: old.answers,
        score: score,
        createdAt: old.createdAt);
    if (accepted) await updateStatus(old.reportId, ReportStatus.matched);
    _emit();
  }

  @override
  Future<String> getHandoverToken(String claimId) async {
    final claim = _claims[claimId];
    if (claim == null ||
        claim.status != ClaimStatus.verified ||
        _reports
            .every((r) => r.id != claim.reportId || r.ownerUid != _user?.uid))
      throw RepoException('Verify the claim before preparing handover.');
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
        _tokens[claimId] != token)
      throw RepoException('This QR is invalid or expired.');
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
        _reports
            .every((r) => r.id != claim.reportId || r.ownerUid != _user?.uid) ||
        !_scanned.contains(claimId))
      throw RepoException('Scan the one-time QR before confirming.');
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

  // ---------------- Handover Requests ----------------

  @override
  Future<void> sendHandoverRequest(
    Report target,
    String message,
  ) async {
    final u = _user;

    if (u == null) {
      throw RepoException('Please sign in first.');
    }

    if (target.ownerUid == u.uid) {
      throw RepoException('This is your own report.');
    }

    final nid = '${target.ownerUid}_claim_${target.id}_${u.uid}';

    if (_notifs.containsKey(nid)) {
      throw RepoException('You already sent a request for this report.');
    }

    _notifs[nid] = AppNotification(
      id: nid,
      recipientUid: target.ownerUid,
      fromUid: u.uid,
      fromName: u.name,
      fromEmail: u.email,
      type: NotificationType.claim,
      title: target.isLost
          ? 'Someone may have found your item'
          : 'Someone says this item is theirs',
      body: message.trim(),
      reportId: target.id,
      otherReportId: '',
      score: 0,
      read: false,
      createdAt: DateTime.now(),
      claimStatus: ClaimStatus.pending,
    );

    _emit();
  }

  @override
  Stream<List<AppNotification>> watchHandoverRequests(String reportId) {
    return _watch<List<AppNotification>>(() {
      final uid = _user?.uid;

      final requests = _notifs.values.where((n) {
        return n.type == NotificationType.claim &&
            n.reportId == reportId &&
            n.recipientUid == uid;
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return requests;
    });
  }

  @override
  Future<void> respondToHandoverRequest(
    AppNotification request,
    bool accepted,
  ) async {
    final u = _user;

    if (u == null) {
      throw RepoException('Please sign in first.');
    }

    final storedRequest = _notifs[request.id];

    if (storedRequest == null || storedRequest.type != NotificationType.claim) {
      throw RepoException('Handover request not found.');
    }

    if (storedRequest.recipientUid != u.uid) {
      throw RepoException('Only the report owner can respond to this request.');
    }

    if (storedRequest.claimStatus != ClaimStatus.pending) {
      throw RepoException('This request has already been processed.');
    }

    final reportExists = _reports.any(
      (r) => r.id == storedRequest.reportId && r.ownerUid == u.uid,
    );

    if (!reportExists) {
      throw RepoException('Report not found or access denied.');
    }

    final newStatus = accepted ? ClaimStatus.accepted : ClaimStatus.declined;

    // Update the original request.
    _notifs[request.id] = AppNotification(
      id: storedRequest.id,
      recipientUid: storedRequest.recipientUid,
      fromUid: storedRequest.fromUid,
      fromName: storedRequest.fromName,
      fromEmail: storedRequest.fromEmail,
      type: storedRequest.type,
      title: storedRequest.title,
      body: storedRequest.body,
      reportId: storedRequest.reportId,
      otherReportId: storedRequest.otherReportId,
      score: storedRequest.score,
      read: true,
      createdAt: storedRequest.createdAt,
      claimStatus: newStatus,
    );

    // Send a response notification to the original requester.
    final responseId = '${request.id}_response';

    _notifs[responseId] = AppNotification(
      id: responseId,
      recipientUid: storedRequest.fromUid,
      fromUid: u.uid,
      fromName: u.name,
      fromEmail: u.email,
      type: NotificationType.response,
      title: accepted
          ? 'Your handover request was accepted'
          : 'Your handover request was declined',
      body: accepted
          ? '${u.name} accepted your request. You can now contact the owner to arrange a safe handover.'
          : '${u.name} declined your handover request.',
      reportId: storedRequest.reportId,
      otherReportId: '',
      score: 0,
      read: false,
      createdAt: DateTime.now(),
      claimStatus: newStatus,
    );

    _emit();
  }
}
