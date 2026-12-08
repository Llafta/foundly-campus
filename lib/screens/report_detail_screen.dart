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
import '../widgets/ownership_claims.dart';

class ReportDetailScreen extends StatefulWidget {
  final String reportId;
  final bool isGuest;
  final VoidCallback? onSignIn;

  const ReportDetailScreen({
    super.key,
    required this.reportId,
    this.isGuest = false,
    this.onSignIn,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  late final Stream<Report?> _stream = repo.watchReport(widget.reportId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        title: Text(
          'Report details',
          style: AppText.display(size: 20, weight: FontWeight.w700),
        ),
        backgroundColor: AppColors.offWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkNavy),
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

          return _DetailBody(
            report: report,
            isGuest: widget.isGuest,
            onSignIn: widget.onSignIn,
          );
        },
      ),
    );
  }
}

class _DetailBody extends StatefulWidget {
  final Report report;
  final bool isGuest;
  final VoidCallback? onSignIn;

  const _DetailBody({
    required this.report,
    required this.isGuest,
    required this.onSignIn,
  });

  @override
  State<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends State<_DetailBody> {
  bool _statusUpdating = false;

  /// Photo, AI labels, GPS distance and a "read aloud" (TTS) button.
  Widget _extras(Report report) {
    final dist = LocationService.instance.distanceTo(report.lat, report.lng);
    final validTags =
        report.imageLabels.where((tag) => tag.trim().isNotEmpty).toList();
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
      if (validTags.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 4, children: [
          for (final l in validTags)
            Chip(
              avatar: const Icon(Icons.auto_awesome, size: 14),
              label: Text(l, style: const TextStyle(fontSize: 12)),
            ),
        ]),
      ],
      if (report.hasGps) ...[
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.location_on_outlined,
              size: 18, color: AppColors.slate),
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
        onPressed: () =>
            TtsService.instance.speak(LocalSi.speakReport(report), force: true),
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
          await UrpService.award(
              me.uid, LocalSi.pointsResolved, 'Report resolved');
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
          color: Color(0xFF0B2545),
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
              color: Color(0xFFD6EFFF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: Color(0xFF0B2545),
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
                    color: Color(0xFF0B2545),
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080B2545),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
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
                  color: Color(0xFF0B2545),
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
                          color: Color(0xFF0B2545),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Private verification',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0B2545),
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

          if (report.type == ReportType.found)
            OwnershipClaimsSection(report: report),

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
                ],
              ],
            ),
          ),

          if (report.status == ReportStatus.open)
            _MatchesSection(report: report),
        ]

        // GUEST ACTION
        else if (widget.isGuest && report.status != ReportStatus.resolved) ...[
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Sign in to continue'),
                const Text(
                  'Sign in or create an account to claim or manage a report.',
                  style: TextStyle(
                    color: AppColors.slate,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: widget.onSignIn,
                    child: const Text('Sign In'),
                  ),
                ),
              ],
            ),
          ),
        ]

        // VISITOR AREA
        else if (report.status != ReportStatus.resolved &&
            report.type == ReportType.found) ...[
          OwnershipClaimsSection(report: report),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(
                  report.isLost ? 'Found this item?' : 'Claim this item',
                ),
                const Text(
                  'Verify a detail only the owner knows to arrange a safe campus handover.',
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
                    icon: const Icon(Icons.verified_user_outlined),
                    label: Text(
                      report.isLost
                          ? 'Report that you found it'
                          : 'This is mine · Verify',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.darkNavy,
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
          if (report.status == ReportStatus.open)
            _MatchesSection(report: report),
        ] else
          _card(
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Color(0xFF0096FF),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'This report has been resolved.',
                    style: TextStyle(
                      color: Color(0xFF0B2545),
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

class _HandoverRequestsSectionState extends State<_HandoverRequestsSection> {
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
        await UrpService.award(
            me.uid, LocalSi.pointsHandoverAccepted, 'Handover accepted');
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

  Future<void> _openSafeHandover(
    BuildContext context,
    Report report,
    AppNotification request,
  ) async {
    final closed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SafeHandoverSheet(report: report, request: request),
    );
    if (closed == true && context.mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case ClaimStatus.accepted:
        return Color(0xFF0096FF);

      case ClaimStatus.declined:
        return Color(0xFFE58C7C);

      default:
        return Color(0xFFEAB308);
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080B2545),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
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
                    color: Color(0xFF0B2545),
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
                    color: Color(0xFF0B2545),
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
                    color: Color(0xFF0B2545),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Review requests before arranging the handover.',
                  style: TextStyle(
                    color: AppColors.slate,
                    fontSize: 13,
                    height: 1.5,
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
                  color: Color(0xFF0B2545),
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
                  onStartHandover: request.claimStatus ==
                              ClaimStatus.accepted &&
                          widget.report.status != ReportStatus.resolved
                      ? () => _openSafeHandover(context, widget.report, request)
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
  final VoidCallback? onStartHandover;

  const _RequestCard({
    required this.request,
    required this.statusColor,
    required this.statusLabel,
    required this.processing,
    required this.onAccept,
    required this.onDecline,
    this.onStartHandover,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Color(0xFFF8FAFC),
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
                  color: Color(0xFF0B2545).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: Color(0xFF0B2545),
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
                        color: Color(0xFF0B2545),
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
                color: Color(0xFF0B2545),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
          if (onStartHandover != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onStartHandover,
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text('Start Safe Handover'),
              ),
            ),
          ],
          if (request.claimStatus == ClaimStatus.pending) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Color(0xFFCE6F62),
                      side: const BorderSide(
                        color: Color(0xFFE7A49A),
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
                      backgroundColor: Color(0xFF0B2545),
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

class _MatchPlaceholder extends StatelessWidget {
  const _MatchPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      color: Color(0xFFD6EFFF),
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        color: Color(0xFF0B2545),
        size: 23,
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
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x080B2545),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Possible matches',
              style: TextStyle(
                color: Color(0xFF0B2545),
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
                  return Row(
                    children: [
                      SizedBox(
                        width: 76,
                        height: 76,
                        child: Image.asset(
                          'assets/mascot/Penguin2_002_r1_c2.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          "No matching reports yet. You'll get an alert as soon as one appears.",
                          style: TextStyle(
                            color: AppColors.slate,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    for (final match in snapshot.data!)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: match.report.hasPhoto
                                ? Image.memory(
                                    base64Decode(match.report.photoThumb),
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const _MatchPlaceholder(),
                                  )
                                : const _MatchPlaceholder(),
                          ),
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
                            backgroundColor: AppColors.cyanTint,
                            label: Text(
                              '${match.score}%',
                              style: AppText.mono(
                                  size: 12, color: AppColors.secondary),
                            ),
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

class _SafeHandoverSheet extends StatefulWidget {
  final Report report;
  final AppNotification request;

  const _SafeHandoverSheet({required this.report, required this.request});

  @override
  State<_SafeHandoverSheet> createState() => _SafeHandoverSheetState();
}

class _SafeHandoverSheetState extends State<_SafeHandoverSheet> {
  bool _confirming = false;
  bool _closed = false;
  String? _error;

  String get _code {
    final hash = (widget.report.id.hashCode ^ widget.request.id.hashCode).abs();
    return 'TMU-${hash.toString().padLeft(6, '0').substring(0, 6)}';
  }

  Future<void> _confirmHandover() async {
    if (_confirming) return;
    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      await repo.updateStatus(widget.report.id, ReportStatus.resolved);
      final me = repo.currentUser;
      if (me != null) {
        await UrpService.award(
            me.uid, LocalSi.pointsResolved, 'Safe handover completed');
      }
      if (mounted) setState(() => _closed = true);
    } on RepoException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final spot = r.handoverNote.isNotEmpty ? r.handoverNote : r.location;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.cardShadow,
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: _closed
            ? Column(
                key: const ValueKey('closed'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/mascot/Penguin2_009_r3_c3.png',
                      height: 110,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Case closed',
                      textAlign: TextAlign.center,
                      style: AppText.display(size: 24)),
                  const SizedBox(height: 6),
                  const Text(
                    'Your item has been safely returned.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.onSurfaceVariant, fontSize: 15),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Back to Campus Feed'),
                  ),
                ],
              )
            : Column(
                key: const ValueKey('handover'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Safe Handover', style: AppText.display(size: 22)),
                  const SizedBox(height: 6),
                  Text(
                    'Meet at a safe campus point and verify this one-time code together.',
                    style: const TextStyle(
                        color: AppColors.onSurfaceVariant, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.offWhite,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.cyan.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.qr_code_2_rounded,
                            size: 84, color: AppColors.darkNavy),
                        const SizedBox(height: 8),
                        Text(_code,
                            style: AppText.mono(
                                size: 18, color: AppColors.secondary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Owner: ${r.ownerName}',
                      style: const TextStyle(fontSize: 13)),
                  Text('Other party: ${widget.request.fromName}',
                      style: const TextStyle(fontSize: 13)),
                  Text('Safe point: $spot',
                      style: const TextStyle(fontSize: 13)),
                  Text('Time: ${fmtDateTime(DateTime.now())}',
                      style: const TextStyle(fontSize: 13)),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!,
                        style: const TextStyle(
                            color: AppColors.error, fontSize: 13)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _confirming ? null : _confirmHandover,
                    icon: _confirming
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(_confirming
                        ? 'Closing case...'
                        : 'Confirm Safe Handover'),
                  ),
                ],
              ),
      ),
    );
  }
}
