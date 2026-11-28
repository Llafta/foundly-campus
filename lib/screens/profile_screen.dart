import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/report.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';
import '../widgets/urp_card.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final Stream<List<Report>> _stream = repo.watchReports();

  Future<void> _contactSupport() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@foundly.app',
      queryParameters: {'subject': 'Foundly Campus support'},
    );
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final u = repo.currentUser;

    if (u == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<List<Report>>(
      stream: _stream,
      builder: (context, snap) {
        final mine = (snap.data ?? const <Report>[])
            .where((r) => r.ownerUid == u.uid)
            .toList();

        final open = mine
            .where((r) => r.status != ReportStatus.resolved)
            .length;

        final done = mine
            .where((r) => r.status == ReportStatus.resolved)
            .length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            16,
            18,
            16,
            32,
          ),
          children: [
            // ----------------------------------------------------------
            // PROFILE HEADER
            // ----------------------------------------------------------
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.border,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: AppColors.navy,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          u.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                            color: AppColors.slate,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: repo.isDemo
                                ? AppColors.amber
                                .withValues(alpha: 0.18)
                                : AppColors.teal
                                .withValues(alpha: 0.12),
                            borderRadius:
                            BorderRadius.circular(20),
                          ),
                          child: Text(
                            repo.isDemo
                                ? 'DEMO MODE'
                                : 'FIREBASE LIVE',
                            style: TextStyle(
                              color: AppColors.navy,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ----------------------------------------------------------
            // URP (reputation points judged by Local SI)
            // ----------------------------------------------------------
            UrpCard(uid: u.uid),

            const SizedBox(height: 14),

            // ----------------------------------------------------------
            // STATS
            // ----------------------------------------------------------
            Row(
              children: [
                _stat(
                  context,
                  '${mine.length}',
                  'Reports',
                ),
                const SizedBox(width: 8),
                _stat(
                  context,
                  '$open',
                  'Active',
                ),
                const SizedBox(width: 8),
                _stat(
                  context,
                  '$done',
                  'Resolved',
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ----------------------------------------------------------
            // CONTACT SUPPORT
            // ----------------------------------------------------------
            OutlinedButton.icon(
              onPressed: _contactSupport,
              icon: const Icon(Icons.email_outlined, size: 19),
              label: const Text('Contact support'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                minimumSize: const Size(double.infinity, 44),
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // ----------------------------------------------------------
            // SIGN OUT
            // ----------------------------------------------------------
            OutlinedButton.icon(
              onPressed: () => repo.signOut(),
              icon: const Icon(
                Icons.logout_rounded,
                size: 19,
              ),
              label: const Text(
                'Sign out',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                minimumSize: const Size(
                  double.infinity,
                  44,
                ),
                side: const BorderSide(
                  color: AppColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 26),

            // ----------------------------------------------------------
            // REPORT HISTORY
            // ----------------------------------------------------------
            Row(
              children: [
                Expanded(
                  child: Text(
                    'My report history',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (mine.isNotEmpty)
                  Text(
                    '${mine.length} total',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 10),

            if (snap.hasError)
              ErrorView(
                message:
                'Could not load history.\n${snap.error}',
              )
            else if (!snap.hasData)
              const Padding(
                padding: EdgeInsets.all(24),
                child: LoadingView(),
              )
            else if (mine.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: EmptyView(
                    icon: Icons.history_rounded,
                    message:
                    'You have not posted any reports yet.',
                  ),
                )
              else
                for (final r in mine)
                  ReportCard(report: r),
          ],
        );
      },
    );
  }

  Widget _stat(
      BuildContext context,
      String value,
      String label,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 6,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                color: AppColors.slate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}