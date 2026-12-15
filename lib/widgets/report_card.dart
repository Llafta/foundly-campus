import 'dart:convert';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/report.dart';
import '../screens/report_detail_screen.dart';
import '../theme.dart';
import '../utils.dart';
import 'common.dart';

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
  final VoidCallback? onSignIn;

  const ReportCard({
    super.key,
    required this.report,
    this.matchScore,
    this.onSignIn,
  });

  void _open(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportDetailScreen(
          reportId: report.id,
          isGuest: repo.currentUser == null,
          onSignIn: onSignIn,
        ),
      ),
    );
  }

  Widget _mediaPlaceholder(bool lost) {
    return Container(
      color: lost ? AppColors.lostBg : AppColors.foundBg,
      alignment: Alignment.center,
      child: Icon(
        categoryIcon(report.category),
        size: 36,
        color: lost ? AppColors.lostFg : AppColors.foundFg,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    final isMine = r.ownerUid == repo.currentUser?.uid;
    final lost = r.isLost;
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.5),
          width: 1,
        ),
        boxShadow: AppColors.cardShadow,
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
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.openBg,
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.link_rounded,
                      color: AppColors.navy,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Possible match · $matchScore%',
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // REPORT INFORMATION
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: double.infinity,
                    height: 100,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (r.hasPhoto)
                          Image.memory(
                            base64Decode(r.photoThumb),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _mediaPlaceholder(lost),
                          )
                        else
                          _mediaPlaceholder(lost),
                        Positioned(
                          top: 6,
                          left: 6,
                          right: 6,
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              TypeBadge(r.type),
                              StatusChip(r.status),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  r.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: AppColors.slate,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        r.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.slate,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeAgo(r.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.slate,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => _open(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                    padding: EdgeInsets.zero,
                    side: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.8)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    isMine ? 'Manage' : 'View',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
