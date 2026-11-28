import 'dart:convert';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/app_notification.dart';
import '../models/report.dart';
import '../services/local_si.dart';
import '../services/location_service.dart';
import '../services/matching.dart';
import '../services/tts_service.dart';
import '../services/urp_service.dart';
import '../services/repository.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import '../widgets/handover.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;

  const ReportDetailScreen({
    super.key,
    required this.reportId,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  late final Stream<Report?> _stream = repo.watchReport(widget.reportId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text(
          'Report details',
          style: TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: AppColors.navy),
      ),
      body: StreamBuilder<Report?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(
              message: 'Could not load this report.\n${snap.error}',
            );
          }

          if (snap.connectionState == ConnectionState.waiting &&
              !snap.hasData) {
            return const LoadingView();
          }

          final report = snap.data;

          if (report == null) {
            return const EmptyView(
              icon: Icons.search_off,
              message: 'This report no longer exists.',
            );
          }

          return _DetailBody(report: report);
        },
      ),
    );
  }
}

class _DetailBody extends StatefulWidget {
  final Report report;

  const _DetailBody({required this.report});

  @override
  State<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends State<_DetailBody> {
  bool _statusUpdating = false;

  /// Photo, AI labels, GPS distance and a "read aloud" (TTS) button.
  Widget _extras(Report report) {
    final dist = LocationService.instance.distanceTo(report.lat, report.lng);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (report.hasPhoto) ...[
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.memory(
            base64Decode(report.photoThumb),
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ],
      if (report.imageLabels.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final l in report.imageLabels)
            Chip(
              avatar: const Icon(Icons.auto_awesome, size: 14),
              label: Text(l, style: const TextStyle(fontSize: 12)),
            ),
        ]),
      ],
      if (report.hasGps) ...[
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.location_on_outlined, size: 18, color: AppColors.slate),
          const SizedBox(width: 6),
          Text(
            dist == null
                ? 'GPS: ${report.lat!.toStringAsFixed(4)}, ${report.lng!.toStringAsFixed(4)}'
                : 'About ${LocationService.format(dist)} from you',
            style: const TextStyle(color: AppColors.slate, fontSize: 13),
          ),
        ]),
      ],
      const SizedBox(height: 6),
      TextButton.icon(
        onPressed: () => TtsService.instance.speak(LocalSi.speakReport(report), force: true),
        icon: const Icon(Icons.volume_up_outlined),
        label: const Text('Read aloud'),
      ),
    ]);
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _change(BuildContext context, String to) async {
    if (_statusUpdating) return;
    setState(() => _statusUpdating = true);

    try {
      if (to == ReportStatus.resolved) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Mark as resolved?'),
            content: const Text(
              'Use this when the item has been handed back to its owner. '
                  'A resolved report cannot be reopened.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Resolve'),
              ),
            ],
          ),
        );

        if (ok != true) return;
      }

      await repo.updateStatus(widget.report.id, to);

      if (to == ReportStatus.resolved) {
        final me = repo.currentUser;
        if (me != null) {
          await UrpService.award(me.uid, LocalSi.pointsResolved, 'Report resolved');
        }
      }

      if (context.mounted) {
        _snack(context, 'Status updated to $to.');
      }
    } on RepoException catch (e) {
      if (context.mounted) {
        _snack(context, e.message);
      }
    } finally {
      if (mounted) setState(() => _statusUpdating = false);
    }
  }

  Future<void> _contact(BuildContext context) {
    return requestHandover(context, widget.report);
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: AppColors.navy,
              size: 21,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final isOwner = report.ownerUid == repo.currentUser?.uid;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
      children: [
        // ITEM OVERVIEW
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TypeBadge(report.type),
                  const SizedBox(width: 8),
                  StatusChip(report.status),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                report.title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (report.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  report.description,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
              ],
              _extras(report),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ITEM INFORMATION
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Item information'),
              _infoCard(
                icon: Icons.category_outlined,
                label: 'Category',
                value: report.category,
              ),
              _infoCard(
                icon: Icons.place_outlined,
                label: 'Campus location',
                value: report.location,
              ),
              _infoCard(
                icon: Icons.schedule_rounded,
                label: report.isLost ? 'Lost at' : 'Found at',
                value: fmtDateTime(report.eventTime),
              ),
              _infoCard(
                icon: Icons.person_outline,
                label: 'Posted by',
                value: '${report.ownerName} · ${timeAgo(report.createdAt)}',
              ),
              if (report.handoverNote.isNotEmpty)
                _infoCard(
                  icon: Icons.inventory_2_outlined,
                  label: 'Handover note',
                  value: report.handoverNote,
                ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // OWNER AREA
        if (isOwner) ...[
          FutureBuilder<String?>(
            future: repo.getPrivateDetail(report.id),
            builder: (context, snapshot) {
              if (snapshot.data == null || snapshot.data!.isEmpty) {
                return const SizedBox.shrink();
              }

              return _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.lock_outline,
                          color: AppColors.navy,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Private verification',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      snapshot.data!,
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Only you can see this information.',
                      style: TextStyle(
                        color: AppColors.slate,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 16),

          // HANDOVER REQUESTS
          _HandoverRequestsSection(report: report),

          const SizedBox(height: 16),

          // MANAGE REPORT
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Manage report'),
                const Text(
                  'Update the status when there is progress '
                      'in returning or recovering the item.',
                  style: TextStyle(
                    color: AppColors.slate,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                if (report.status == ReportStatus.resolved)
                  const Text(
                    'This report is resolved. No further changes are possible.',
                    style: TextStyle(color: AppColors.slate),
                  )
                else ...[
                  if (report.status == ReportStatus.open)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _statusUpdating
                            ? null
                            : () => _change(context, ReportStatus.matched),
                        icon: const Icon(Icons.link),
                        label: const Text('Mark as matched'),
                      ),
                    ),
                  if (report.status == ReportStatus.matched)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _statusUpdating
                            ? null
                            : () => _change(context, ReportStatus.open),
                        icon: const Icon(Icons.undo),
                        label: const Text('Reopen report'),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _statusUpdating
                          ? null
                          : () => _change(context, ReportStatus.resolved),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Mark as resolved'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (report.status == ReportStatus.open)
            _MatchesSection(report: report),
        ]

        // VISITOR AREA
        else if (report.status != ReportStatus.resolved) ...[
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(
                  report.isLost ? 'Found this item?' : 'Claim this item',
                ),
                const Text(
                  'Send a request to the report owner to arrange '
                      'a safe handover.',
                  style: TextStyle(
                    color: AppColors.slate,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _contact(context),
                    icon: const Icon(Icons.mail_outline),
                    label: Text(
                      report.isLost
                          ? 'I found this item'
                          : 'This is mine',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: AppColors.slate,
                      size: 19,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Safety first: meet in a public campus place. '
                            'The owner should verify the item before handover.',
                        style: TextStyle(
                          color: AppColors.slate,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ] else
          _card(
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: AppColors.teal,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'This report has been resolved.',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _HandoverRequestsSection extends StatefulWidget {
  final Report report;

  const _HandoverRequestsSection({
    required this.report,
  });

  @override
  State<_HandoverRequestsSection> createState() =>
      _HandoverRequestsSectionState();
}

class _HandoverRequestsSectionState
    extends State<_HandoverRequestsSection> {
  final Set<String> _respondingRequestIds = {};

  Future<void> _respond(
      AppNotification request,
      bool accepted,
      ) async {
    if (!_respondingRequestIds.add(request.id)) return;
    setState(() {});

    try {
      await repo.respondToHandoverRequest(
        request,
        accepted,
      );

      final me = repo.currentUser;
      if (accepted && me != null) {
        await UrpService.award(me.uid, LocalSi.pointsHandoverAccepted, 'Handover accepted');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accepted
                ? 'Handover request accepted.'
                : 'Handover request declined.',
          ),
        ),
      );
    } on RepoException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _respondingRequestIds.remove(request.id));
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case ClaimStatus.accepted:
        return AppColors.teal;

      case ClaimStatus.declined:
        return Colors.redAccent;

      default:
        return AppColors.amber;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case ClaimStatus.accepted:
        return 'Accepted';

      case ClaimStatus.declined:
        return 'Declined';

      default:
        return 'Pending';
    }
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppNotification>>(
      stream: repo.watchHandoverRequests(widget.report.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Handover requests',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Could not load requests: ${snapshot.error}',
                  style: const TextStyle(
                    color: AppColors.slate,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData) {
          return _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Handover requests',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 14),
                LinearProgressIndicator(),
              ],
            ),
          );
        }

        final requests = snapshot.data!;

        if (requests.isEmpty) {
          return _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Handover requests',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'No one has sent a handover request for this report yet.',
                  style: TextStyle(
                    color: AppColors.slate,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        }

        return _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Handover requests',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Review requests before arranging the handover.',
                style: TextStyle(
                  color: AppColors.slate,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              for (final request in requests)
                _RequestCard(
                  request: request,
                  statusColor: _statusColor(request.claimStatus),
                  statusLabel: _statusLabel(request.claimStatus),
                  processing: _respondingRequestIds.contains(request.id),
                  onAccept: request.claimStatus == ClaimStatus.pending &&
                          !_respondingRequestIds.contains(request.id)
                      ? () => _respond(request, true)
                      : null,
                  onDecline: request.claimStatus == ClaimStatus.pending &&
                          !_respondingRequestIds.contains(request.id)
                      ? () => _respond(request, false)
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  final AppNotification request;
  final Color statusColor;
  final String statusLabel;
  final bool processing;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  const _RequestCard({
    required this.request,
    required this.statusColor,
    required this.statusLabel,
    required this.processing,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.fromName,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      request.fromEmail,
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              request.body,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
          if (request.claimStatus == ClaimStatus.pending) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(
                        color: Colors.redAccent,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                    ),
                    child: processing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: onAccept,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                    ),
                    child: processing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MatchesSection extends StatefulWidget {
  final Report report;

  const _MatchesSection({required this.report});

  @override
  State<_MatchesSection> createState() => _MatchesSectionState();
}

class _MatchesSectionState extends State<_MatchesSection> {
  late final Future<List<MatchResult>> _future =
  repo.findMatchesFor(widget.report);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Possible matches',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Matched by category, location and shared keywords. '
                  'A match is only a candidate, not proof of ownership.',
              style: TextStyle(
                color: AppColors.slate,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            FutureBuilder<List<MatchResult>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(
                    'Could not check matches: ${snapshot.error}',
                  );
                }

                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: LinearProgressIndicator(),
                  );
                }

                if (snapshot.data!.isEmpty) {
                  return const Text(
                    'No matching reports yet. '
                        'You will get a notification when one appears.',
                    style: TextStyle(
                      color: AppColors.slate,
                      height: 1.5,
                    ),
                  );
                }

                return Column(
                  children: [
                    for (final match in snapshot.data!)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          title: Text(
                            match.report.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${match.report.location}\n'
                                '${match.reasons.join(' • ')}',
                          ),
                          isThreeLine: true,
                          trailing: Chip(
                            label: Text('${match.score}/100'),
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ReportDetailScreen(
                                  reportId: match.report.id,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
