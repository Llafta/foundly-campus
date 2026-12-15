import 'package:flutter/material.dart';

import '../config.dart';
import '../l10n.dart';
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
          return const LoadingView();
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
            // Simple section header — no decorative card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppStrings.of(context).lostItems,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (list.isNotEmpty)
                      Text(
                        '${list.length}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.slate,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  AppStrings.of(context).activeReports,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.slate),
                ),
              ),
            ),

            if (list.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyView(
                  icon: Icons.search_off_rounded,
                  message: AppStrings.of(context).noReportsFound,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final report = list[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ReportCard(
                          report: report,
                          onSignIn: () => widget.onSignIn?.call(false),
                          matchScore: Matcher.bestScore(report, mineOpen),
                        ),
                      );
                    },
                    childCount: list.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
