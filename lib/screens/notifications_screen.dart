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

enum _AlertFilter { all, unread, requests }

class _NotificationsTabState extends State<NotificationsTab> {
  _AlertFilter _filter = _AlertFilter.all;
  late final Stream<List<AppNotification>> _stream = repo.watchNotifications();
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
          const SnackBar(
              content: Text('Could not mark notifications as read.')),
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
            message: 'Could not load notifications.\n${snap.error}',
          );
        }

        if (!snap.hasData) {
          return const LoadingView(message: 'Loading notifications...');
        }

        final list = snap.data!;
        final unreadIds = list.where((n) => !n.read).map((n) => n.id).toList();
        final unreadCount = unreadIds.length;
        final visible = switch (_filter) {
          _AlertFilter.all => list,
          _AlertFilter.unread => list.where((n) => !n.read).toList(),
          _AlertFilter.requests => list
              .where((n) =>
                  n.type == NotificationType.claim ||
                  n.type == NotificationType.claimNew)
              .toList(),
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/Temu Launchin Logo.png',
                    width: 30,
                    height: 30,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'TEMU',
                    style: TextStyle(
                      color: Color(0xFF0B2545),
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alerts',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: const Color(0xFF0B2545),
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Stay updated on your reports.',
                    style: TextStyle(color: AppColors.slate, fontSize: 15),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip('All', _AlertFilter.all),
                          const SizedBox(width: 6),
                          _filterChip(
                              'Unread ($unreadCount)', _AlertFilter.unread),
                          const SizedBox(width: 6),
                          _filterChip('Requests', _AlertFilter.requests),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: unreadIds.isEmpty || _markingAllRead
                        ? null
                        : () => _markAllRead(unreadIds),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF0B2545),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      minimumSize: const Size(44, 44),
                    ),
                    child: _markingAllRead
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Mark all read',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const _EmptyNotifications()
                  : visible.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              _filter == _AlertFilter.unread
                                  ? 'No unread alerts.'
                                  : 'No request alerts yet.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.slate,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: visible.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) => _NotificationCard(
                            notification: visible[i],
                            onTap: () => _open(visible[i]),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _filterChip(String label, _AlertFilter filter) {
    final selected = _filter == filter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filter = filter),
      backgroundColor: Colors.white,
      selectedColor: const Color(0xFF0B2545),
      side: BorderSide(
        color: selected ? const Color(0xFF0B2545) : AppColors.border,
      ),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF0B2545),
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      visualDensity: VisualDensity.compact,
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
    final isClaim =
        n.type == NotificationType.claim || n.type == NotificationType.claimNew;
    final unread = !n.read;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: unread ? const Color(0xFFEFF6FF) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unread
                  ? const Color(0xFF0096FF).withValues(alpha: 0.36)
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
                      ? const Color(0xFFEAB308).withValues(alpha: 0.20)
                      : const Color(0xFF0096FF).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isClaim ? Icons.mail_outline_rounded : Icons.link_rounded,
                  color: isClaim
                      ? const Color(0xFF0B2545)
                      : const Color(0xFF0096FF),
                  size: 21,
                ),
              ),

              const SizedBox(width: 12),

              // --------------------------------------------------------
              // CONTENT
              // --------------------------------------------------------
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  unread ? FontWeight.w800 : FontWeight.w600,
                              color: const Color(0xFF0B2545),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeAgo(n.createdAt),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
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
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                              color: Color(0xFF0096FF),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'Unread',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0096FF),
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
              width: 156,
              height: 156,
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.openBg,
                shape: BoxShape.circle,
              ),
              child: Image.asset(
                'assets/mascot/Penguin2_002_r1_c2.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'All caught up!',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0B2545),
                  ),
            ),
            const SizedBox(height: 7),
            Text(
              'We will let you know when a possible match or handover request appears.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
