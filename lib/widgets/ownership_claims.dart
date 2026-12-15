import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/app_notification.dart';
import '../models/report.dart';
import '../config.dart';
import '../services/answer_matcher.dart';
import '../services/repository.dart';
import '../theme.dart';
import 'handover.dart';

class OwnershipClaimsSection extends StatelessWidget {
  final Report report;
  const OwnershipClaimsSection({super.key, required this.report});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<OwnershipClaim>>(
        stream: repo.watchClaims(report.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text('Could not load claims: ${snapshot.error}');
          }
          if (!snapshot.hasData) return const LinearProgressIndicator();
          final owner = report.ownerUid == repo.currentUser?.uid;
          final claims = snapshot.data!;
          if (!owner && claims.isEmpty) return const SizedBox.shrink();
          return Card(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(owner ? 'Ownership claims' : 'Your claim',
                            style: Theme.of(context).textTheme.titleMedium),
                        if (claims.isEmpty)
                          const Padding(
                              padding: EdgeInsets.only(top: 10),
                              child: Text('No claims yet.')),
                        for (final claim in claims)
                          _ClaimTile(
                              report: report, claim: claim, owner: owner),
                      ])));
        },
      );
}

class _ClaimTile extends StatefulWidget {
  final Report report;
  final OwnershipClaim claim;
  final bool owner;
  const _ClaimTile(
      {required this.report, required this.claim, required this.owner});
  @override
  State<_ClaimTile> createState() => _ClaimTileState();
}

class _ClaimTileState extends State<_ClaimTile> {
  bool busy = false;
  String? token;
  String? error;

  Future<void> review(bool accepted, int score) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await repo.reviewClaim(widget.claim.id, accepted, score);
    } on RepoException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> showCode() async {
    try {
      final value = await repo.getHandoverToken(widget.claim.id);
      if (!mounted) return;
      setState(() => token = value);
      await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('One time handover QR'),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    QrImageView(data: value, size: 220),
                    const SizedBox(height: 12),
                    Text(
                        'Meet at ${handoverPoints[widget.claim.dropPointId] ?? widget.claim.dropPointId}.')
                  ]),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Close'))
                  ]));
    } on RepoException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  Future<void> scan() async {
    final value = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const _QrScanner()));
    if (value == null || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await repo.scanHandoverToken(widget.claim.id, value);
    } on RepoException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> complete() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await repo.completeHandover(widget.claim.id);
    } on RepoException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.claim;
    final status = c.status;
    return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.owner ? c.claimantName : 'Claim status: $status',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('Safe point: ${handoverPoints[c.dropPointId] ?? c.dropPointId}'),
          if (widget.owner && status == ClaimStatus.submitted)
            FutureBuilder<List<String>>(
              future: repo.getVerificationAnswers(widget.report.id),
              builder: (context, answers) {
                final ownerAnswers = answers.data ?? [];
                final eval = ownerAnswers.length == c.answers.length
                    ? AnswerMatcher.evaluateAll(ownerAnswers, c.answers)
                    : null;

                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FutureBuilder<List<String>>(
                        future: repo.getVerificationQuestions(widget.report.id),
                        builder: (context, questions) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < c.answers.length; i++) ...[
                              Text(
                                questions.data != null &&
                                        questions.data!.length > i
                                    ? questions.data![i]
                                    : 'Question ${i + 1}',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.slate),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      c.answers[i],
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  if (eval != null && i < eval.results.length)
                                    _MatchBadge(eval.results[i]),
                                ],
                              ),
                              if (eval != null && i < eval.results.length)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    eval.results[i].reason,
                                    style: const TextStyle(
                                        fontSize: 11, color: AppColors.slate),
                                  ),
                                ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ),
                      ),
                      if (answers.hasData && answers.data!.length == 3)
                        Wrap(spacing: 8, children: [
                          TextButton(
                              onPressed: busy ? null : () => review(false, 0),
                              child: const Text('Reject')),
                          FilledButton(
                              onPressed: (busy ||
                                      (eval != null && !eval.mayProceed))
                                  ? null
                                  : () => review(true, eval?.score ?? 0),
                              child: const Text('Verify claim')),
                        ]),
                      if (eval != null && !eval.mayProceed && !answers.hasError)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'Fewer than 2 answers match. Review carefully before accepting.',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.amber),
                          ),
                        ),
                    ]);
              },
            ),
          if (status == ClaimStatus.verified && widget.owner)
            OutlinedButton.icon(
                onPressed: busy ? null : showCode,
                icon: const Icon(Icons.qr_code),
                label:
                    Text(token == null ? 'Show handover QR' : 'Show QR again')),
          if (status == ClaimStatus.verified && !widget.owner)
            OutlinedButton.icon(
                onPressed: busy ? null : scan,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan holder’s QR')),
          if (status == ClaimStatus.scanned && widget.owner)
            FilledButton.icon(
                onPressed: busy ? null : complete,
                icon: const Icon(Icons.check),
                label: const Text('Confirm handover')),
          if (status == ClaimStatus.completed)
            const Text('Handover completed.'),
          if (error != null)
            Text(error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ]));
  }
}

/// Compact visual indicator for one answer's match level.
class _MatchBadge extends StatelessWidget {
  final AnswerMatchResult result;
  const _MatchBadge(this.result);

  @override
  Widget build(BuildContext context) {
    final (icon, color, tooltip) = switch (result.level) {
      AnswerMatchLevel.exact => (
          Icons.check_circle_rounded,
          AppColors.secondary,
          'Exact match'
        ),
      AnswerMatchLevel.normalized => (
          Icons.check_circle_outline_rounded,
          AppColors.secondary,
          'Equivalent phrasing'
        ),
      AnswerMatchLevel.possible => (
          Icons.help_outline_rounded,
          AppColors.temuCyan,
          'Possible match — review'
        ),
      AnswerMatchLevel.uncertain => (
          Icons.warning_amber_rounded,
          AppColors.amber,
          'Uncertain — clarify with claimant'
        ),
      AnswerMatchLevel.mismatch => (
          Icons.cancel_outlined,
          Colors.redAccent,
          'Does not match'
        ),
    };
    return Tooltip(
      message: tooltip,
      child: Icon(icon, size: 17, color: color),
    );
  }
}

class _QrScanner extends StatelessWidget {
  const _QrScanner();
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Scan handover QR')),
      body: MobileScanner(onDetect: (capture) {
        final code = capture.barcodes.firstOrNull?.rawValue;
        if (code != null && code.isNotEmpty) Navigator.pop(context, code);
      }));
}
