import 'package:flutter_test/flutter_test.dart';
import 'package:foundly_campus/models/app_notification.dart';
import 'package:foundly_campus/models/report.dart';
import 'package:foundly_campus/services/demo_repository.dart';
import 'package:foundly_campus/services/repository.dart';

void main() {
  test('ownership Q&A and one-time handover resolve the report', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final created = await repo.createReport(
      Report(
        id: '',
        type: ReportType.found,
        ownerUid: '',
        ownerName: '',
        category: 'Wallet / Cards',
        title: 'Test wallet',
        description: 'Brown wallet',
        location: 'Library',
        eventTime: DateTime.now(),
        status: ReportStatus.open,
        handoverNote: '',
        createdAt: DateTime.now(),
      ),
      verificationQuestions: const ['Color?', 'Mark?', 'Contents?'],
      verificationAnswers: const ['brown', 'small star', 'student card'],
    );
    var report = (await repo.watchReports().first)
        .firstWhere((r) => r.id == created.reportId);
    await expectLater(
      repo.updateStatus(report.id, ReportStatus.resolved),
      throwsA(isA<RepoException>()),
    );

    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    final claimId = await repo.submitClaim(
        report, const ['brown', 'small star', 'student card'], 'library');

    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final claim = (await repo.watchClaims(report.id).first)
        .firstWhere((c) => c.id == claimId);
    expect(claim.answers, hasLength(3));
    expect(await repo.getVerificationAnswers(report.id),
        ['brown', 'small star', 'student card']);
    await repo.reviewClaim(claimId, true, 3);
    report = (await repo.watchReports().first)
        .firstWhere((r) => r.id == created.reportId);
    expect(report.status, ReportStatus.matched);
    expect(report.activeClaimId, claimId);
    final firstQr = await repo.getHandoverToken(claimId);
    expect(await repo.getHandoverToken(claimId), firstQr);
    await expectLater(
      repo.updateStatus(report.id, ReportStatus.open),
      throwsA(isA<RepoException>()),
    );
    await expectLater(
      repo.updateStatus(report.id, ReportStatus.matched),
      throwsA(isA<RepoException>()),
    );
    await expectLater(
      repo.updateStatus(report.id, ReportStatus.resolved),
      throwsA(isA<RepoException>()),
    );
    await expectLater(
      repo.completeHandover(claimId),
      throwsA(isA<RepoException>()),
    );

    final qr = await repo.getHandoverToken(claimId);
    expect(qr, hasLength(48));

    await expectLater(
      repo.scanHandoverToken(claimId, qr),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    await expectLater(
      repo.scanHandoverToken(claimId, 'invalid-token'),
      throwsA(isA<RepoException>()),
    );
    await repo.scanHandoverToken(claimId, qr);
    await expectLater(
      repo.scanHandoverToken(claimId, qr),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await expectLater(
      repo.updateStatus(report.id, ReportStatus.resolved),
      throwsA(isA<RepoException>()),
    );
    await repo.completeHandover(claimId);
    await expectLater(
      repo.completeHandover(claimId),
      throwsA(isA<RepoException>()),
    );

    report = (await repo.watchReports().first)
        .firstWhere((r) => r.id == created.reportId);
    expect(report.status, ReportStatus.resolved);

    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    await expectLater(
      repo.scanHandoverToken(claimId, qr),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
    await repo.signUp('New Claimant', 'new-claimant@demo.test', 'demo1234');
    await expectLater(
      repo.submitClaim(report, const ['brown', 'star', 'card'], 'library'),
      throwsA(isA<RepoException>()),
    );
  });

  test('matched found reports reject new ownership claims', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final created = await repo.createReport(
      Report(
        id: '',
        type: ReportType.found,
        ownerUid: '',
        ownerName: '',
        category: 'Wallet / Cards',
        title: 'Matched wallet',
        description: 'Brown wallet with a star',
        location: 'Library',
        eventTime: DateTime.now(),
        status: ReportStatus.open,
        handoverNote: '',
        createdAt: DateTime.now(),
      ),
      verificationQuestions: const ['Color?', 'Mark?', 'Contents?'],
      verificationAnswers: const ['brown', 'star', 'card'],
    );
    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    final openReport = (await repo.watchReport(created.reportId).first)!;
    final claimId = await repo.submitClaim(
        openReport, const ['brown', 'star', 'card'], 'library');
    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.reviewClaim(claimId, true, 3);
    await repo.signOut();
    await repo.signIn('alafta@demo.test', 'demo1234');
    await expectLater(
      repo.submitClaim(openReport, const ['brown', 'star', 'card'], 'library'),
      throwsA(isA<RepoException>()),
    );
  });

  test('claimant can read prompts without reading the private answer key',
      () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final created = await repo.createReport(
      Report(
        id: '',
        type: ReportType.found,
        ownerUid: '',
        ownerName: '',
        category: 'Wallet / Cards',
        title: 'Private prompt wallet',
        description: 'A wallet with distinctive contents',
        location: 'Library',
        eventTime: DateTime.now(),
        status: ReportStatus.open,
        handoverNote: '',
        createdAt: DateTime.now(),
      ),
      verificationQuestions: const [
        'What color is the lining?',
        'What mark is on the clasp?',
        'What is inside the small pocket?',
      ],
      verificationAnswers: const [
        'secret-answer-one',
        'secret-answer-two',
        'secret-answer-three',
      ],
    );
    final report = (await repo.watchReport(created.reportId).first)!;

    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    expect(await repo.getVerificationQuestions(report.id), [
      'What color is the lining?',
      'What mark is on the clasp?',
      'What is inside the small pocket?',
    ]);
    expect(await repo.getVerificationAnswers(report.id), isEmpty);

    await repo.submitClaim(
      report,
      const ['blue', 'moon', 'student card'],
      'library',
    );
    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    expect(await repo.getVerificationAnswers(report.id), [
      'secret-answer-one',
      'secret-answer-two',
      'secret-answer-three',
    ]);
  });

  test('failed second claim approval leaves claim and report consistent',
      () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final created = await repo.createReport(
      Report(
        id: '',
        type: ReportType.found,
        ownerUid: '',
        ownerName: '',
        category: 'Wallet / Cards',
        title: 'Single active claim wallet',
        description: 'Brown wallet with a star',
        location: 'Library',
        eventTime: DateTime.now(),
        status: ReportStatus.open,
        handoverNote: '',
        createdAt: DateTime.now(),
      ),
      verificationQuestions: const ['Color?', 'Mark?', 'Contents?'],
      verificationAnswers: const ['brown', 'star', 'card'],
    );
    final report = (await repo.watchReport(created.reportId).first)!;

    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    final firstId = await repo.submitClaim(
        report, const ['brown', 'star', 'card'], 'library');
    await repo.signOut();
    await repo.signIn('alafta@demo.test', 'demo1234');
    final secondId = await repo.submitClaim(
        report, const ['brown', 'star', 'card'], 'security');

    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.reviewClaim(firstId, true, 3);
    await expectLater(
      repo.reviewClaim(secondId, true, 3),
      throwsA(isA<RepoException>()),
    );

    final claims = await repo.watchClaims(report.id).first;
    final first = claims.firstWhere((claim) => claim.id == firstId);
    final second = claims.firstWhere((claim) => claim.id == secondId);
    final updatedReport = (await repo.watchReport(report.id).first)!;
    expect(first.status, ClaimStatus.verified);
    expect(second.status, ClaimStatus.submitted);
    expect(second.score, 0);
    expect(updatedReport.status, ReportStatus.matched);
    expect(updatedReport.activeClaimId, firstId);
    expect(updatedReport.activeClaimId, isNot(secondId));

    await expectLater(
      repo.getHandoverToken(secondId),
      throwsA(isA<RepoException>()),
    );
    final qr = await repo.getHandoverToken(firstId);
    await repo.signOut();
    await repo.signIn('alafta@demo.test', 'demo1234');
    await expectLater(
      repo.scanHandoverToken(secondId, qr),
      throwsA(isA<RepoException>()),
    );
    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    await repo.scanHandoverToken(firstId, qr);
    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await expectLater(
      repo.completeHandover(secondId),
      throwsA(isA<RepoException>()),
    );
    await repo.completeHandover(firstId);
    final resolved = (await repo.watchReport(report.id).first)!;
    expect(resolved.status, ReportStatus.resolved);
    expect(resolved.activeClaimId, firstId);
  });

  test('stale open snapshot cannot claim a verified report', () async {
    final repo = DemoRepository();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    final created = await repo.createReport(
      Report(
        id: '',
        type: ReportType.found,
        ownerUid: '',
        ownerName: '',
        category: 'Wallet / Cards',
        title: 'Stale snapshot wallet',
        description: 'Brown wallet with a star',
        location: 'Library',
        eventTime: DateTime.now(),
        status: ReportStatus.open,
        handoverNote: '',
        createdAt: DateTime.now(),
      ),
      verificationQuestions: const ['Color?', 'Mark?', 'Contents?'],
      verificationAnswers: const ['brown', 'star', 'card'],
    );
    final staleOpen = (await repo.watchReport(created.reportId).first)!;
    expect(staleOpen.status, ReportStatus.open);

    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    final claimId = await repo.submitClaim(
        staleOpen, const ['brown', 'star', 'card'], 'library');
    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.reviewClaim(claimId, true, 3);

    await repo.signOut();
    await repo.signIn('alafta@demo.test', 'demo1234');
    await expectLater(
      repo.submitClaim(staleOpen, const ['brown', 'star', 'card'], 'security'),
      throwsA(isA<RepoException>()),
    );
  });
}
