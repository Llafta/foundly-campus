import 'package:flutter/material.dart';

import '../config.dart';
import '../models/report.dart';
import '../services/matching.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';

/// "Lost" tab: everything that is currently missing on campus
/// (LOST reports not yet resolved).
class LostTab extends StatefulWidget {
  final ValueChanged<bool>? onSignIn;

  const LostTab({super.key, this.onSignIn});

  @override
  State<LostTab> createState() => _LostTabState();
}

class _LostTabState extends State<LostTab> {
  late final Stream<List<Report>> _stream = repo.watchReports();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Report>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return ErrorView(
            message:
            'Could not load lost items.\n${snap.error}',
          );
        }

        if (!snap.hasData) {
          return const LoadingView(
            message: 'Loading...',
          );
        }

        final uid = repo.currentUser?.uid ?? '';
        final all = snap.data!;

        final mineOpen = all
            .where(
              (r) =>
          r.ownerUid == uid &&
              r.status == ReportStatus.open,
        )
            .toList();

        final list = all
            .where(
              (r) =>
          r.type == ReportType.lost &&
              r.status != ReportStatus.resolved,
        )
            .toList()
          ..sort(
                (a, b) => b.createdAt.compareTo(a.createdAt),
          );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ----------------------------------------------------------
            // HEADER
            // ----------------------------------------------------------
            Padding(
              padding: const EdgeInsets.fromLTRB(
                18,
                18,
                18,
                12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    list.isEmpty
                        ? 'Nothing is currently missing on campus.'
                        : 'Items reported missing on campus.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                ],
              ),
            ),

            // ----------------------------------------------------------
            // CONTENT
            // ----------------------------------------------------------
            Expanded(
              child: list.isEmpty
                  ? const EmptyView(
                icon: Icons.sentiment_satisfied_alt,
                message: 'No missing items right now.',
              )
                  : ListView(
                padding: const EdgeInsets.fromLTRB(
                  0,
                  0,
                  0,
                  24,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      2,
                      18,
                      10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.navy,
                            borderRadius:
                            BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${list.length} ${list.length == 1 ? 'item' : 'items'} missing',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  for (final r in list)
                    ReportCard(
                      report: r,
                      onSignIn: () => widget.onSignIn?.call(false),
                      matchScore:
                      Matcher.bestScore(r, mineOpen),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
