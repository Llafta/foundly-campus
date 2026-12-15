import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/models/report.dart';
import 'package:foundly_campus/services/demo_repository.dart';
import 'package:foundly_campus/services/repository.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Report _foundDraft({String title = 'Test wallet', String location = 'Library'}) =>
    Report(
      id: '',
      type: ReportType.found,
      ownerUid: '',
      ownerName: '',
      category: 'Wallet / Cards',
      title: title,
      description: 'Brown wallet',
      location: location,
      eventTime: DateTime.now(),
      status: ReportStatus.open,
      handoverNote: '',
      createdAt: DateTime.now(),
    );

const _qs = ['Color?', 'Mark?', 'Contents?'];
const _as = ['brown', 'star', 'card'];

/// Creates a found report owned by [ownerEmail], returns its ID.
Future<String> _createFound(DemoRepository repo, String ownerEmail) async {
  await repo.signIn(ownerEmail, 'demo1234');
  final r = await repo.createReport(
    _foundDraft(),
    verificationQuestions: _qs,
    verificationAnswers: _as,
  );
  await repo.signOut();
  return r.reportId;
}

/// Submits a claim for [reportId] from [claimantEmail], returns claim ID.
Future<String> _submitClaim(
    DemoRepository repo, String claimantEmail, String reportId) async {
  await repo.signIn(claimantEmail, 'demo1234');
  final report = (await repo.watchReport(reportId).first)!;
  final id = await repo.submitClaim(report, _as, 'library');
  await repo.signOut();
  return id;
}

/// Owner at [ownerEmail] reviews and accepts [claimId].
Future<void> _acceptClaim(
    DemoRepository repo, String ownerEmail, String claimId) async {
  await repo.signIn(ownerEmail, 'demo1234');
  await repo.reviewClaim(claimId, true, 3);
  await repo.signOut();
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  // -------------------------------------------------------------------------
  // QR token: non-owner cannot generate
  // -------------------------------------------------------------------------
  test('non-owner cannot generate a handover QR token', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    // Claimant (not owner) tries to call getHandoverToken — must fail.
    await repo.signIn('maha@demo.test', 'demo1234');
    await expectLater(
      repo.getHandoverToken(cid),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // QR token: wrong claim ID cannot generate token even for same report owner
  // -------------------------------------------------------------------------
  test('owner cannot get a token for a non-active claim', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');

    // Two claimants submit.
    final cid1 = await _submitClaim(repo, 'maha@demo.test', rid);
    final cid2 = await _submitClaim(repo, 'alafta@demo.test', rid);

    // Accept first claim — cid2 stays SUBMITTED.
    await _acceptClaim(repo, 'rayhan@demo.test', cid1);

    // Owner tries to get token for the non-active (not verified) claim.
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await expectLater(
      repo.getHandoverToken(cid2),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // QR scan: wrong claimant cannot scan
  // -------------------------------------------------------------------------
  test('wrong claimant cannot scan the handover QR', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    await repo.signIn('rayhan@demo.test', 'demo1234');
    final qr = await repo.getHandoverToken(cid);
    await repo.signOut();

    // A different signed-in user (the owner themselves) cannot scan.
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await expectLater(
      repo.scanHandoverToken(cid, qr),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();

    // A completely unrelated third party cannot scan.
    await repo.signIn('alafta@demo.test', 'demo1234');
    await expectLater(
      repo.scanHandoverToken(cid, qr),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // QR scan: scan after report resolved is rejected
  // -------------------------------------------------------------------------
  test('QR scan is rejected after the report is already resolved', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    await repo.signIn('rayhan@demo.test', 'demo1234');
    final qr = await repo.getHandoverToken(cid);
    await repo.signOut();

    // Claimant scans successfully.
    await repo.signIn('maha@demo.test', 'demo1234');
    await repo.scanHandoverToken(cid, qr);
    await repo.signOut();

    // Owner completes handover — report becomes RESOLVED.
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.completeHandover(cid);
    await repo.signOut();

    // Claimant attempts to scan again after resolution — must fail.
    await repo.signIn('maha@demo.test', 'demo1234');
    await expectLater(
      repo.scanHandoverToken(cid, qr),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // completeHandover: idempotent rejection
  // -------------------------------------------------------------------------
  test('completeHandover is rejected the second time', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    await repo.signIn('rayhan@demo.test', 'demo1234');
    final qr = await repo.getHandoverToken(cid);
    await repo.signOut();

    await repo.signIn('maha@demo.test', 'demo1234');
    await repo.scanHandoverToken(cid, qr);
    await repo.signOut();

    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.completeHandover(cid);

    // Second call must fail.
    await expectLater(
      repo.completeHandover(cid),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // completeHandover: requires prior scan (no skipping the QR step)
  // -------------------------------------------------------------------------
  test('completeHandover without prior scan is rejected', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    // Owner generates QR but claimant never scans.
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.getHandoverToken(cid);

    // Owner tries to confirm without the scan step.
    await expectLater(
      repo.completeHandover(cid),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // completeHandover: non-owner cannot confirm
  // -------------------------------------------------------------------------
  test('non-owner cannot confirm handover completion', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    await repo.signIn('rayhan@demo.test', 'demo1234');
    final qr = await repo.getHandoverToken(cid);
    await repo.signOut();

    await repo.signIn('maha@demo.test', 'demo1234');
    await repo.scanHandoverToken(cid, qr);

    // Claimant (not owner) calls completeHandover — must fail.
    await expectLater(
      repo.completeHandover(cid),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // Report status: verified claim blocks MATCHED→OPEN reopen
  // -------------------------------------------------------------------------
  test('report with active verified claim cannot be reopened to OPEN', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    await repo.signIn('rayhan@demo.test', 'demo1234');
    final report = (await repo.watchReport(rid).first)!;
    expect(report.status, ReportStatus.matched);
    expect(report.activeClaimId, cid);

    await expectLater(
      repo.updateStatus(rid, ReportStatus.open),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // Report status: direct RESOLVED via updateStatus is always rejected
  // -------------------------------------------------------------------------
  test('updateStatus to RESOLVED is always rejected', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');

    await repo.signIn('rayhan@demo.test', 'demo1234');
    await expectLater(
      repo.updateStatus(rid, ReportStatus.resolved),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // Report status: direct MATCHED via updateStatus is always rejected
  // -------------------------------------------------------------------------
  test('updateStatus to MATCHED directly is always rejected', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');

    await repo.signIn('rayhan@demo.test', 'demo1234');
    await expectLater(
      repo.updateStatus(rid, ReportStatus.matched),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // Claim: rejected claim cannot proceed to handover
  // -------------------------------------------------------------------------
  test('rejected claim cannot generate a handover token', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);

    // Owner rejects the claim.
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.reviewClaim(cid, false, 0);

    // Owner tries to get a token for the rejected claim — must fail.
    await expectLater(
      repo.getHandoverToken(cid),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // Claim: activeClaimId is set only to the accepted claim, not a co-submitted one
  // -------------------------------------------------------------------------
  test('activeClaimId is bound only to the verified claim', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid1 = await _submitClaim(repo, 'maha@demo.test', rid);
    final cid2 = await _submitClaim(repo, 'alafta@demo.test', rid);

    await _acceptClaim(repo, 'rayhan@demo.test', cid1);

    final report = (await repo.watchReport(rid).first)!;
    expect(report.activeClaimId, cid1);
    expect(report.activeClaimId, isNot(cid2));
    expect(report.status, ReportStatus.matched);
  });

  // -------------------------------------------------------------------------
  // QR token: invalid token value is rejected by scanHandoverToken
  // -------------------------------------------------------------------------
  test('scanHandoverToken rejects an incorrect token value', () async {
    final repo = DemoRepository();
    final rid = await _createFound(repo, 'rayhan@demo.test');
    final cid = await _submitClaim(repo, 'maha@demo.test', rid);
    await _acceptClaim(repo, 'rayhan@demo.test', cid);

    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.getHandoverToken(cid); // generates token
    await repo.signOut();

    await repo.signIn('maha@demo.test', 'demo1234');
    await expectLater(
      repo.scanHandoverToken(cid, 'not-the-real-token'),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });
}
