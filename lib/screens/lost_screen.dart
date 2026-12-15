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
            message: 'Could not load lost items.\n${snap.error}',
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
              (r) => r.ownerUid == uid && r.status == ReportStatus.open,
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

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.lostBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.search_rounded,
                            color: AppColors.lostFg),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lost items on campus',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Browse active reports and check suggested matches for your reports.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: AppColors.slate, height: 1.35),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (list.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyView(
                  icon: Icons.sentiment_satisfied_alt,
                  message: 'No active lost item reports right now.',
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.lostBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${list.length} active ${list.length == 1 ? 'report' : 'reports'}',
                        style: const TextStyle(
                          color: AppColors.lostFg,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final report = list[index];
                    return ReportCard(
                      report: report,
                      onSignIn: () => widget.onSignIn?.call(false),
                      matchScore: Matcher.bestScore(report, mineOpen),
                    );
                  },
                  childCount: list.length,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        );
      },
    );
  }
}
