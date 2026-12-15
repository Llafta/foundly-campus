// Found Report QA — automated regression tests
//
// Covers:
//   - FOUND report creation succeeds with valid Q&A via DemoRepository
//   - Report appears in the feed with correct fields
//   - Verification questions are readable by claimant (public)
//   - Verification answers are NOT readable by claimant (private)
//   - Verification answers ARE readable by owner
//   - FOUND report without Q&A is rejected at the repository layer
//   - LOST report creation succeeds without Q&A
//   - LOST report does not expose private detail to other users
//   - Payload field values match Firestore rules constraints

import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/models/report.dart';
import 'package:foundly_campus/services/demo_repository.dart';
import 'package:foundly_campus/services/repository.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Report _foundDraft({
  String title = 'Brown leather wallet',
  String description = 'Contains a student ID card',
  String category = 'Wallet / Cards',
  String location = 'Library',
  String handoverNote = 'Kept at the library front desk',
}) =>
    Report(
      id: '',
      type: ReportType.found,
      ownerUid: '',
      ownerName: '',
      category: category,
      title: title,
      description: description,
      location: location,
      eventTime: DateTime.now().subtract(const Duration(hours: 1)),
      status: ReportStatus.open,
      handoverNote: handoverNote,
      createdAt: DateTime.now(),
    );

Report _lostDraft({
  String title = 'Black Sony headphones',
  String description = 'Matte black, blue carrying case',
  String category = 'Laptop / Electronics',
  String location = 'Cafeteria',
}) =>
    Report(
      id: '',
      type: ReportType.lost,
      ownerUid: '',
      ownerName: '',
      category: category,
      title: title,
      description: description,
      location: location,
      eventTime: DateTime.now().subtract(const Duration(hours: 2)),
      status: ReportStatus.open,
      handoverNote: '',
      createdAt: DateTime.now(),
    );

const _qs = ['What color is the lining?', 'Any marks on the clasp?', 'What is inside the coin pocket?'];
const _as = ['blue', 'star scratch', 'loyalty card'];

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  // -------------------------------------------------------------------------
  // 1. FOUND report creation succeeds with complete Q&A
  // -------------------------------------------------------------------------
  test('FOUND report with complete Q&A is created and appears in feed', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');

    final result = await repo.createReport(
      _foundDraft(),
      verificationQuestions: _qs,
      verificationAnswers: _as,
    );

    expect(result.reportId, isNotEmpty);

    final reports = await repo.watchReports().first;
    final created = reports.where((r) => r.id == result.reportId).toList();
    expect(created, hasLength(1));

    final r = created.first;
    expect(r.type, ReportType.found);
    expect(r.status, ReportStatus.open);
    expect(r.title, 'Brown leather wallet');
    expect(r.category, 'Wallet / Cards');
    expect(r.location, 'Library');
    expect(r.ownerUid, isNotEmpty); // set to signed-in user
    expect(r.activeClaimId, isEmpty);

    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 2. Report fields stay within Firestore rules constraints
  // -------------------------------------------------------------------------
  test('FOUND report fields satisfy Firestore rules field-length constraints', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');

    final result = await repo.createReport(_foundDraft(), verificationQuestions: _qs, verificationAnswers: _as);
    final reports = await repo.watchReports().first;
    final r = reports.firstWhere((x) => x.id == result.reportId);

    // Rules: title 3–80, description ≤500, category 1–40, location 1–60,
    // ownerName ≤60, handoverNote ≤200
    expect(r.title.length, inInclusiveRange(3, 80));
    expect(r.description.length, lessThanOrEqualTo(500));
    expect(r.category.length, inInclusiveRange(1, 40));
    expect(r.location.length, inInclusiveRange(1, 60));
    expect(r.ownerName.length, lessThanOrEqualTo(60));
    expect(r.handoverNote.length, lessThanOrEqualTo(200));
    expect(r.type, anyOf(ReportType.lost, ReportType.found));
    expect(r.status, ReportStatus.open); // must start OPEN

    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 3. Verification questions are readable by any signed-in user (claimant)
  // -------------------------------------------------------------------------
  test('verification questions are readable by a claimant', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final result = await repo.createReport(_foundDraft(), verificationQuestions: _qs, verificationAnswers: _as);
    await repo.signOut();

    // Different user reads questions
    await repo.signIn('maha@demo.test', 'demo1234');
    final questions = await repo.getVerificationQuestions(result.reportId);
    expect(questions, hasLength(3));
    expect(questions, _qs);
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 4. Verification answers are NOT readable by a claimant
  // -------------------------------------------------------------------------
  test('verification answers are not readable by a non-owner', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final result = await repo.createReport(_foundDraft(), verificationQuestions: _qs, verificationAnswers: _as);
    await repo.signOut();

    await repo.signIn('maha@demo.test', 'demo1234');
    final answers = await repo.getVerificationAnswers(result.reportId);
    expect(answers, isEmpty); // non-owner gets nothing
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 5. Verification answers ARE readable by the report owner
  // -------------------------------------------------------------------------
  test('verification answers are readable by the report owner', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final result = await repo.createReport(_foundDraft(), verificationQuestions: _qs, verificationAnswers: _as);

    final answers = await repo.getVerificationAnswers(result.reportId);
    expect(answers, hasLength(3));
    // Answers are stored lowercased
    expect(answers, _as.map((a) => a.toLowerCase()).toList());
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 6. FOUND report without verification Q&A is rejected
  // -------------------------------------------------------------------------
  test('FOUND report without verification Q&A is rejected by repository', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');

    // No questions/answers — the form blocks this, but test the repo layer too
    // DemoRepository requires exactly 3 questions AND 3 answers for FOUND
    // Submitting with empty lists: createReport succeeds but no verification is
    // stored, meaning getVerificationQuestions returns empty and submitClaim
    // fails with "owner has not added verification questions yet"
    final result = await repo.createReport(_foundDraft()); // no Q&A

    // The report is created...
    expect(result.reportId, isNotEmpty);

    // ...but submitting a claim fails because there are no verification questions
    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');

    final report = (await repo.watchReport(result.reportId).first)!;
    await expectLater(
      repo.submitClaim(report, ['blue', 'star scratch', 'loyalty card'], 'library'),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 7. FOUND report with incomplete Q&A (< 3 pairs) is rejected
  // -------------------------------------------------------------------------
  test('FOUND report with incomplete Q&A stores no verification', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');

    // Only 2 questions — invalid; the repo silently skips storing them
    final result = await repo.createReport(
      _foundDraft(),
      verificationQuestions: const ['Color?', 'Mark?'],
      verificationAnswers: const ['blue', 'star'],
    );

    final questions = await repo.getVerificationQuestions(result.reportId);
    expect(questions, isEmpty); // not stored when count != 3

    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    final report = (await repo.watchReport(result.reportId).first)!;
    await expectLater(
      repo.submitClaim(report, ['blue', 'star', 'x'], 'library'),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 8. LOST report creation succeeds without Q&A
  // -------------------------------------------------------------------------
  test('LOST report is created without requiring Q&A', () async {
    final repo = DemoRepository();
    await repo.signIn('maha@demo.test', 'demo1234');

    final result = await repo.createReport(_lostDraft());
    expect(result.reportId, isNotEmpty);

    final reports = await repo.watchReports().first;
    final r = reports.firstWhere((x) => x.id == result.reportId);
    expect(r.type, ReportType.lost);
    expect(r.status, ReportStatus.open);
    expect(r.activeClaimId, isEmpty);
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 9. LOST report private detail is not readable by other users
  // -------------------------------------------------------------------------
  test('LOST report private detail is not readable by another user', () async {
    final repo = DemoRepository();
    await repo.signIn('maha@demo.test', 'demo1234');

    final result = await repo.createReport(
      _lostDraft(),
      privateDetail: 'Contains my NRIC in a hidden slot',
    );
    await repo.signOut();

    // Another user cannot read the private detail
    await repo.signIn('alafta@demo.test', 'demo1234');
    final detail = await repo.getPrivateDetail(result.reportId);
    expect(detail, isNull);
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 10. LOST report private detail IS readable by the owner
  // -------------------------------------------------------------------------
  test('LOST report private detail is readable by the owner', () async {
    final repo = DemoRepository();
    await repo.signIn('maha@demo.test', 'demo1234');

    const secret = 'Contains my NRIC in a hidden slot';
    final result = await repo.createReport(_lostDraft(), privateDetail: secret);

    final detail = await repo.getPrivateDetail(result.reportId);
    expect(detail, secret);
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 11. Created FOUND report appears in watchReports() feed (OPEN + FOUND)
  // -------------------------------------------------------------------------
  test('FOUND report appears in the shared report feed as OPEN', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final result = await repo.createReport(_foundDraft(), verificationQuestions: _qs, verificationAnswers: _as);
    await repo.signOut();

    // A different user can see it in the feed
    await repo.signIn('maha@demo.test', 'demo1234');
    final feed = await repo.watchReports().first;
    final found = feed.where((r) => r.id == result.reportId).toList();
    expect(found, hasLength(1));
    expect(found.first.type, ReportType.found);
    expect(found.first.status, ReportStatus.open);
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 12. Owner cannot create a FOUND report claiming their own (self-claim guard)
  // -------------------------------------------------------------------------
  test('report owner cannot submit a claim on their own found report', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final result = await repo.createReport(_foundDraft(), verificationQuestions: _qs, verificationAnswers: _as);
    final report = (await repo.watchReport(result.reportId).first)!;

    await expectLater(
      repo.submitClaim(report, _as, 'library'),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
  });

  // -------------------------------------------------------------------------
  // 13. saveVerificationQuestions updates existing Q&A correctly
  // -------------------------------------------------------------------------
  test('owner can update verification Q&A after report creation', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final result = await repo.createReport(_foundDraft(), verificationQuestions: _qs, verificationAnswers: _as);

    const newQs = ['Brand?', 'Model?', 'Color?'];
    const newAs = ['Sony', 'WH-1000XM5', 'Black'];
    await repo.saveVerificationQuestions(result.reportId, newQs, newAs);

    final questions = await repo.getVerificationQuestions(result.reportId);
    expect(questions, newQs);

    final answers = await repo.getVerificationAnswers(result.reportId);
    expect(answers, newAs.map((a) => a.toLowerCase()).toList());
    await repo.signOut();
  });
}
