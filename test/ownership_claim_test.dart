import 'package:flutter_test/flutter_test.dart';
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
    final qr = await repo.getHandoverToken(claimId);
    expect(qr, hasLength(48));

    await repo.signOut();
    await repo.signIn('maha@demo.test', 'demo1234');
    await repo.scanHandoverToken(claimId, qr);
    await repo.signOut();
    await repo.signIn('rayhan@demo.test', 'demo1234');
    await repo.completeHandover(claimId);

    report = (await repo.watchReports().first)
        .firstWhere((r) => r.id == created.reportId);
    expect(report.status, ReportStatus.resolved);
  });
}
