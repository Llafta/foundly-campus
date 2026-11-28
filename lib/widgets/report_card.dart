
import 'package:flutter/material.dart';

import '../config.dart';
import '../models/report.dart';
import '../screens/report_detail_screen.dart';
import '../theme.dart';
import '../utils.dart';
import 'common.dart';
import 'handover.dart';

IconData categoryIcon(String c) {
  switch (c) {
    case 'Phone':
      return Icons.smartphone;
    case 'Wallet / Cards':
      return Icons.account_balance_wallet_outlined;
    case 'Keys':
      return Icons.vpn_key_outlined;
    case 'Bag':
      return Icons.work_outline;
    case 'Laptop / Electronics':
      return Icons.laptop_mac;
    case 'Books / Notes':
      return Icons.menu_book_outlined;
    case 'Clothing':
      return Icons.checkroom;
    case 'ID / Student Card':
      return Icons.badge_outlined;
    default:
      return Icons.inventory_2_outlined;
  }
}

class ReportCard extends StatelessWidget {
  final Report report;
  final int? matchScore;

  const ReportCard({
    super.key,
    required this.report,
    this.matchScore,
  });

  void _open(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportDetailScreen(
          reportId: report.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    final isMine = r.ownerUid == repo.currentUser?.uid;
    final lost = r.isLost;
    final theme = Theme.of(context);

    Widget? action;

    // Keep the original report action logic.
    if (r.status != ReportStatus.resolved) {
      if (isMine) {
        action = OutlinedButton(
          onPressed: () => _open(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            minimumSize: const Size(double.infinity, 48),
            side: const BorderSide(
              color: AppColors.navy,
              width: 1.4,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'Manage',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      } else if (lost) {
        action = FilledButton(
          onPressed: () => requestHandover(context, r),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'I Found This',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      } else {
        action = FilledButton(
          onPressed: () => requestHandover(context, r),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.amber,
            foregroundColor: AppColors.navy,
            minimumSize: const Size(double.infinity, 48),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'Claim Item',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 7,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.border,
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 7,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // POSSIBLE MATCH BANNER
          if (matchScore != null)
            InkWell(
              onTap: () => _open(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.openBg,
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.border.withValues(
                        alpha: 0.7,
                      ),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.link_rounded,
                      color: AppColors.navy,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Possible match • $matchScore%',
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Text(
                      'View',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // REPORT INFORMATION
          InkWell(
            onTap: () => _open(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                16,
                16,
                12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // CATEGORY ICON
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: lost
                          ? AppColors.lostBg
                          : AppColors.foundBg,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Icon(
                      categoryIcon(r.category),
                      size: 34,
                      color: lost
                          ? AppColors.lostFg
                          : AppColors.foundFg,
                    ),
                  ),

                  const SizedBox(width: 14),

                  // ITEM INFORMATION
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),

                        const SizedBox(height: 8),

                        // TYPE AND STATUS
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            TypeBadge(r.type),
                            StatusChip(r.status),
                          ],
                        ),

                        const SizedBox(height: 9),

                        // LOCATION
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 17,
                              color: AppColors.slate,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                r.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.slate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 4),

                        // TIME
                        Row(
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 16,
                              color: AppColors.slate,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              timeAgo(r.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.slate,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ACTION BUTTON
          if (action != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                16,
              ),
              child: SizedBox(
                width: double.infinity,
                child: action,
              ),
            ),
        ],
      ),
    );
  }
}
