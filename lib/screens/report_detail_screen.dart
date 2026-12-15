import 'dart:convert';

import 'package:flutter/material.dart';

import '../config.dart';
import '../l10n.dart';
import '../models/report.dart';
import '../services/local_si.dart';
import '../services/location_service.dart';
import '../services/matching.dart';
import '../services/tts_service.dart';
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
          AppStrings.of(context).reportDetail,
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
      ValueListenableBuilder<bool>(
        valueListenable: TtsService.instance.speaking,
        builder: (context, speaking, _) => TextButton.icon(
          onPressed: () async {
            if (speaking) {
              await TtsService.instance.stop();
              return;
            }
            final started = await TtsService.instance
                .speak(LocalSi.speakReport(report), force: true);
            if (!started && context.mounted) {
              _snack(context, 'Speech playback is unavailable on this device.');
            }
          },
          icon: Icon(
            speaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
          ),
          label: Text(speaking ? 'Stop reading' : 'Read aloud'),
        ),
      ),
    ]);
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submitOwnershipClaim(BuildContext context) {
    return showOwnershipClaimForm(context, widget.report);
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
              _sectionTitle(AppStrings.of(context).itemInfo),
              _infoCard(
                icon: Icons.category_outlined,
                label: AppStrings.of(context).category,
                value: report.category,
              ),
              _infoCard(
                icon: Icons.place_outlined,
                label: AppStrings.of(context).location,
                value: report.location,
              ),
              _infoCard(
                icon: Icons.schedule_rounded,
                label: report.isLost ? (AppStrings.of(context).lost == 'Lost' ? 'Lost at' : 'Hilang pada') : (AppStrings.of(context).found == 'Found' ? 'Found at' : 'Ditemukan pada'),
                value: fmtDateTime(report.eventTime),
              ),
              _infoCard(
                icon: Icons.person_outline,
                label: AppStrings.of(context).lost == 'Lost' ? 'Posted by' : 'Diposting oleh',
                value: '${report.ownerName} · ${timeAgo(report.createdAt)}',
              ),
              if (report.handoverNote.isNotEmpty)
                _infoCard(
                  icon: Icons.inventory_2_outlined,
                  label: AppStrings.of(context).handoverNote,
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
                Text(
                  report.status == ReportStatus.resolved
                      ? 'This report is resolved. No further changes are possible.'
                      : report.status == ReportStatus.matched
                          ? 'A verified claim is active. Complete the one-time QR handover to resolve this report.'
                          : 'Matching and resolution happen through an ownership claim and QR handover. This report cannot be marked matched or reopened from here.',
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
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
          if (report.status == ReportStatus.open)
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
                      onPressed: () => _submitOwnershipClaim(context),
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
