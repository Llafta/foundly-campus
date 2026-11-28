import 'package:flutter/material.dart';

import '../config.dart';
import '../models/app_notification.dart';
import '../services/repository.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'report_detail_screen.dart';

class NotificationsTab extends StatefulWidget {
  const NotificationsTab({super.key});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  late final Stream<List<AppNotification>> _stream =
  repo.watchNotifications();
  bool _markingAllRead = false;

  Future<void> _markAllRead(List<String> ids) async {
    if (_markingAllRead) return;
    setState(() => _markingAllRead = true);
    try {
      await repo.markAllRead(ids);
    } on RepoException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not mark notifications as read.')),
        );
      }
    } finally {
      if (mounted) setState(() => _markingAllRead = false);
    }
  }

  Future<void> _open(AppNotification n) async {
    try {
      if (!n.read) {
        await repo.markRead(n.id);
      }
    } on RepoException catch (_) {
      // Not critical: still open the report.
    }

    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportDetailScreen(
          reportId: n.reportId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return ErrorView(
            message:
            'Could not load notifications.\n${snap.error}',
          );
        }

        if (!snap.hasData) {
          return const LoadingView(
            message: 'Loading notifications...',
          );
        }

        final list = snap.data!;

        if (list.isEmpty) {
          return const _EmptyNotifications();
        }

        final unreadIds = list
            .where((n) => !n.read)
            .map((n) => n.id)
            .toList();

        final unreadCount = unreadIds.length;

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
                10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alerts',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    unreadCount == 0
                        ? 'You are all caught up.'
                        : 'Stay updated on your reports.',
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
            // UNREAD SUMMARY / ACTION
            // ----------------------------------------------------------
            Padding(
              padding: const EdgeInsets.fromLTRB(
                18,
                4,
                18,
                12,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: unreadCount > 0
                          ? AppColors.navy
                          : AppColors.border,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      unreadCount > 0
                          ? '$unreadCount unread'
                          : 'All read',
                      style: TextStyle(
                        color: unreadCount > 0
                            ? Colors.white
                            : AppColors.slate,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (unreadIds.isNotEmpty || _markingAllRead)
                    TextButton.icon(
                      onPressed: _markingAllRead
                          ? null
                          : () => _markAllRead(unreadIds),
                      icon: _markingAllRead
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.done_all_rounded, size: 17),
                      label: const Text(
                        'Mark all read',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ----------------------------------------------------------
            // NOTIFICATION LIST
            // ----------------------------------------------------------
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  24,
                ),
                itemCount: list.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  return _NotificationCard(
                    notification: list[i],
                    onTap: () => _open(list[i]),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final isClaim = n.type == NotificationType.claim;
    final unread = !n.read;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: unread
                ? AppColors.openBg
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unread
                  ? AppColors.teal.withValues(alpha: 0.28)
                  : AppColors.border,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --------------------------------------------------------
              // ICON
              // --------------------------------------------------------
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isClaim
                      ? AppColors.amber.withValues(alpha: 0.18)
                      : AppColors.teal.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isClaim
                      ? Icons.mail_outline_rounded
                      : Icons.link_rounded,
                  color: isClaim
                      ? AppColors.navy
                      : AppColors.teal,
                  size: 21,
                ),
              ),

              const SizedBox(width: 12),

              // --------------------------------------------------------
              // CONTENT
              // --------------------------------------------------------
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: unread
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeAgo(n.createdAt),
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                            color: AppColors.slate,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    Text(
                      isClaim
                          ? 'From ${n.fromName} (${n.fromEmail}):\n${n.body}'
                          : n.body,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(
                        color: AppColors.slate,
                        height: 1.4,
                      ),
                    ),

                    if (unread) ...[
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.teal,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'Unread',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.teal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 36,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.openBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 34,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No alerts yet',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'We will alert you when a possible match or claim request appears.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                color: AppColors.slate,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
