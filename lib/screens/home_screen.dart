import 'dart:async';

import 'package:flutter/material.dart';

import '../config.dart';
import '../l10n.dart';
import '../models/app_notification.dart';
import '../models/report.dart';
import '../services/location_service.dart';
import '../services/local_store.dart';
import '../services/matching.dart';
import '../services/new_match_notification_tracker.dart';
import '../services/repository.dart';
import '../services/tts_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';
import 'lost_screen.dart';
import 'notifications_screen.dart';
import 'offline_screen.dart';
import 'profile_screen.dart';
import 'report_form_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool isGuest;
  final ValueChanged<bool>? onSignIn;

  const HomeScreen({super.key, this.isGuest = false, this.onSignIn});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index =
      0; // 0 Home, 1 Lost, 2 Alerts, 3 Profile  (Report is a button, not a tab)
  bool _reportMenuOpen = false;
  // Created ONCE so rebuilding never re-subscribes. Each widget that needs data
  // creates its OWN stream (demo-mode streams can only be listened to once).
  late final Stream<List<AppNotification>> _badgeStream =
      repo.watchNotifications();
  final _matchNotificationTracker = NewMatchNotificationTracker();

  void _announceNewMatches(
    List<AppNotification> notifications,
    BuildContext context,
  ) {
    final newMatches = _matchNotificationTracker.observe(notifications);
    if (newMatches.isEmpty || widget.isGuest || _index != 0) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final notification = newMatches.first;
    unawaited(
      TtsService.instance.speak(
        '${notification.title}. ${notification.body}',
      ),
    );
  }

  Future<void> _newReport(String type) async {
    final res = await Navigator.of(context).push<CreateResult>(
      MaterialPageRoute(builder: (_) => ReportFormScreen(initialType: type)),
    );
    _handleCreated(res);
  }

  void _handleCreated(CreateResult? res) {
    if (res == null || !mounted) return;
    final msg = res.matches.isEmpty
        ? 'Report posted. No matches yet - we will notify you when one appears.'
        : 'Report posted. ${res.matches.length} possible match(es) found - see the report details.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['', 'Lost items', 'Notifications', 'My profile'];
    return StreamBuilder<List<AppNotification>>(
      stream: _badgeStream,
      builder: (context, snap) {
        if (snap.hasData) _announceNewMatches(snap.data!, context);
        final unreadList = (snap.data ?? const <AppNotification>[])
            .where((n) => !n.read)
            .toList();
        final unread = unreadList.length;
        return Scaffold(
          extendBody: false,
          appBar: _index == 0 || _index == 2 || (_index == 3 && widget.isGuest)
              ? null
              : AppBar(title: Text(titles[_index])),
          body: Stack(
            children: [
              IndexedStack(
                index: _index,
                children: [
                  ReportsTab(
                    unread: unread,
                    onOpenAlerts: () => setState(() => _index = 2),
                    isGuest: widget.isGuest,
                    onSignIn: widget.onSignIn,
                  ),
                  LostTab(
                    onSignIn: widget.onSignIn,
                  ),
                  const NotificationsTab(),
                  ProfileTab(
                    onGuestAccountAction:
                        widget.isGuest ? widget.onSignIn : null,
                  ),
                ],
              ),
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !_reportMenuOpen,
                  child: AnimatedOpacity(
                    opacity: _reportMenuOpen ? 1 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: GestureDetector(
                      onTap: () => setState(() => _reportMenuOpen = false),
                      child: Container(
                          color: Colors.black.withValues(alpha: 0.55)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BottomBar(
            index: _index,
            unread: unread,
            onTab: (i) => setState(() => _index = i),
            reportMenuOpen: _reportMenuOpen,
            onToggleReportMenu: () => widget.isGuest
                ? widget.onSignIn?.call(false)
                : setState(() => _reportMenuOpen = !_reportMenuOpen),
            onReport: (type) {
              setState(() => _reportMenuOpen = false);
              if (widget.isGuest) {
                widget.onSignIn?.call(false);
              } else {
                _newReport(type);
              }
            },
          ),
        );
      },
    );
  }
}

/// 5 items: Home, Lost, [REPORT - bigger, centre], Alerts, Profile.
class _BottomBar extends StatelessWidget {
  final int index;
  final int unread;
  final ValueChanged<int> onTab;
  final bool reportMenuOpen;
  final VoidCallback onToggleReportMenu;
  final ValueChanged<String> onReport;
  const _BottomBar(
      {required this.index,
      required this.unread,
      required this.onTab,
      required this.reportMenuOpen,
      required this.onToggleReportMenu,
      required this.onReport});

  Widget _item(IconData icon, IconData activeIcon, String label, int i,
      {int badge = 0}) {
    final sel = index == i;
    final color = sel ? AppColors.navy : AppColors.slate;
    return Expanded(
      child: InkWell(
        onTap: () => onTab(i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: badge > 0,
              label: Text('$badge'),
              child: Icon(sel ? activeIcon : icon, color: color),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final reportLabelStyle = Theme.of(context).textTheme.bodyMedium!.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppColors.darkNavy,
        );
    final reportLabelPainter = TextPainter(
      text: TextSpan(text: 'Report', style: reportLabelStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final requiredNavHeight = 56.0 + 2 + reportLabelPainter.height + 8;
    final navHeight = requiredNavHeight > 80 ? requiredNavHeight : 80.0;
    const reportMenuHeight = 140.0;
    final expanded = reportMenuOpen;
    return SizedBox(
      height: navHeight + bottomInset + (expanded ? reportMenuHeight + 16 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 10,
            right: 10,
            bottom: navHeight + bottomInset + 8,
            child: IgnorePointer(
              ignoring: !reportMenuOpen,
              child: AnimatedOpacity(
                opacity: reportMenuOpen ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: AnimatedSlide(
                  offset: reportMenuOpen ? Offset.zero : const Offset(0, 0.22),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: AnimatedScale(
                    scale: reportMenuOpen ? 1 : 0.82,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: SizedBox(
                      height: reportMenuHeight,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _reportChoice(
                                    label: AppStrings.of(context).reportLost,
                                    subtitle: AppStrings.of(context).lost == 'Lost' ? 'Find missing item' : 'Cari barang hilang',
                                    icon: Icons.search_rounded,
                                    color: const Color(0xFFBE123C),
                                    iconColor: Colors.white,
                                    onTap: () => onReport(ReportType.lost),
                                  ),
                                  const SizedBox(width: 48),
                                  _reportChoice(
                                    label: AppStrings.of(context).reportFound,
                                    subtitle: AppStrings.of(context).lost == 'Lost' ? 'Return an item' : 'Kembalikan barang',
                                    icon: Icons.inventory_2_outlined,
                                    color: const Color(0xFF0F766E),
                                    iconColor: Colors.white,
                                    onTap: () => onReport(ReportType.found),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Material(
              color: Colors.white,
              elevation: 4,
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomInset),
                child: SizedBox(
                  height: navHeight,
                  child: Row(children: [
                _item(Icons.home_outlined, Icons.home, 'Home', 0),
                    _item(Icons.search, Icons.search, AppStrings.of(context).lost, 1),
                    Expanded(
                      child: InkWell(
                        onTap: onToggleReportMenu,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedRotation(
                              turns: reportMenuOpen ? 0.125 : 0,
                              duration: const Duration(milliseconds: 250),
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: AppColors.gold,
                                  shape: BoxShape.circle,
                                  boxShadow: AppColors.cardShadow,
                                ),
                                child: const Icon(Icons.add,
                                    size: 32, color: AppColors.darkNavy),
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Report',
                                maxLines: 1,
                                softWrap: false,
                                style: reportLabelStyle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _item(Icons.notifications_outlined, Icons.notifications,
                        AppStrings.of(context).notifications, 2,
                        badge: unread),
                    _item(Icons.person_outline, Icons.person, AppStrings.of(context).profile, 3),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportChoice({
    required String label,
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$label. $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  color: color,
                  shape: const CircleBorder(),
                  elevation: 7,
                  shadowColor: const Color(0x440B2545),
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: Icon(icon, color: iconColor, size: 30),
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  elevation: 4,
                  child: SizedBox(
                    width: 148,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 9),
                      child: Column(
                        children: [
                          Text(label,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Color(0xFF0B2545),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(subtitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Color(0xFF475569), fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReportsTab extends StatefulWidget {
  final int unread;
  final VoidCallback onOpenAlerts;
  final bool isGuest;
  final ValueChanged<bool>? onSignIn;

  const ReportsTab({
    super.key,
    required this.unread,
    required this.onOpenAlerts,
    this.isGuest = false,
    this.onSignIn,
  });

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  String _filter = 'ALL'; // ALL, FOUND, MINE
  final _search = TextEditingController();
  late final Stream<List<Report>> _stream = repo.watchReports();
  List<Report>? _lastCached;

  @override
  void initState() {
    super.initState();
    // GPS: used by the "Nearby" filter and by distances in the report details.
    if (!widget.isGuest) {
      LocationService.instance.current().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Report> _apply(List<Report> all, String uid) {
    final q = _search.text.trim().toLowerCase();
    final list = all.where((r) {
      if (_filter == 'MINE' && r.ownerUid != uid) return false;
      if (_filter == 'LOST' && r.type != ReportType.lost) return false;
      if (_filter == 'FOUND' && r.type != ReportType.found) return false;
      if (_filter == 'NEAR' && !r.hasGps) return false;
      if (q.isNotEmpty) {
        // Search also covers the campus location (e.g. "library").
        final hay = '${r.title} ${r.description} ${r.category} ${r.location}'
            .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList(); // already newest first from the repository
    if (_filter == 'NEAR') {
      double d(Report r) =>
          LocationService.instance.distanceTo(r.lat, r.lng) ?? double.infinity;
      list.sort((a, b) => d(a).compareTo(d(b)));
    }
    return list;
  }

  void _guidelines() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Safety tips'),
        content: const Text(
          '- Meet in a public campus place.\n'
          '- Ask for details only the owner knows.\n'
          '- Never post serial or ID numbers publicly.\n'
          '- A match is a candidate, not proof.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Got it'))
        ],
      ),
    );
  }

  Widget _header() {
    return Material(
      color: AppColors.offWhite,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Image.asset('assets/images/temu_launch_stitch_logo.png',
                  width: 38, height: 38, fit: BoxFit.contain),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('TEMU',
                        style:
                            AppText.display(size: 20, weight: FontWeight.w800)),
                    const Text('Campus Lost & Found',
                        style: TextStyle(
                            color: AppColors.slate, fontSize: 12, height: 1.2)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Safety tips',
                onPressed: _guidelines,
                icon: const Icon(Icons.info_outline, color: AppColors.darkNavy),
              ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: widget.onOpenAlerts,
                icon: Badge(
                  isLabelVisible: widget.unread > 0,
                  label: Text('${widget.unread}'),
                  child: const Icon(Icons.notifications_outlined,
                      color: AppColors.darkNavy),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Nearby tools',
                icon: const Icon(Icons.more_horiz, color: AppColors.darkNavy),
                onSelected: (value) {
                  if (value == 'nearby') {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const OfflineScreen()));
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'nearby', child: Text('Nearby tools')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;
    final activeColor = value == 'ALL' ? AppColors.darkNavy : AppColors.gold;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        showCheckmark: false,
        labelStyle: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color:
                selected && value == 'ALL' ? Colors.white : AppColors.darkNavy),
        backgroundColor: Colors.white,
        selectedColor: activeColor,
        side: BorderSide(color: selected ? activeColor : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      ),
    );
  }

  Widget _searchAndFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search items or places',
                prefixIcon: const Icon(Icons.search, color: AppColors.darkNavy),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppColors.darkNavy, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip(AppStrings.of(context).all, 'ALL'),
                _chip(AppStrings.of(context).lost, 'LOST'),
                _chip(AppStrings.of(context).found, 'FOUND'),
                if (!widget.isGuest) ...[
                  _chip(AppStrings.of(context).nearby, 'NEAR'),
                  _chip(AppStrings.of(context).lost == 'Lost' ? 'My reports' : 'Laporan saya', 'MINE'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final filtered = _search.text.isNotEmpty || _filter != 'ALL';
    final title =
        filtered ? 'No reports match these filters' : 'No campus reports yet';
    final message = filtered
        ? 'Try another search or clear the selected filters.'
        : widget.isGuest
            ? 'Sign in to report a lost or found item.'
            : 'Report a lost or found item to start the campus feed.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            filtered
                ? Icons.filter_list_off_rounded
                : Icons.inventory_2_outlined,
            size: 40,
            color: AppColors.slate,
          ),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: AppText.display(size: 18, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.slate, height: 1.45)),
          if (filtered)
            TextButton(
              onPressed: () {
                _search.clear();
                setState(() => _filter = 'ALL');
              },
              child: const Text('Clear search and filters'),
            )
          else if (widget.isGuest && widget.onSignIn != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton(
                onPressed: () => widget.onSignIn!.call(false),
                child: const Text('Sign in to report'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _reportList(List<Report> reports, List<Report> mineOpen) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 2 : 1;
        if (columns == 1) {
          return Column(
            children: [
              for (final report in reports)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: ReportCard(
                    report: report,
                    onSignIn: () => widget.onSignIn?.call(false),
                    matchScore: Matcher.bestScore(report, mineOpen),
                  ),
                ),
            ],
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: reports.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.82,
          ),
          itemBuilder: (context, index) => ReportCard(
            report: reports[index],
            onSignIn: () => widget.onSignIn?.call(false),
            matchScore: Matcher.bestScore(reports[index], mineOpen),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = repo.currentUser?.uid ?? '';
    return Column(children: [
      _header(),
      Expanded(
        child: StreamBuilder<List<Report>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return ErrorView(
                  message: 'Could not load reports.\n${snap.error}');
            }
            if (!snap.hasData) {
              return const LoadingView(message: 'Loading reports...');
            }
            final all = snap.data!;
            // Keep a copy in SQLite so the app still shows reports without internet.
            if (!identical(all, _lastCached)) {
              _lastCached = all;
              LocalStore.instance.cacheReports(all);
            }
            final mineOpen = all
                .where(
                    (r) => r.ownerUid == uid && r.status == ReportStatus.open)
                .toList();
            final list = _apply(all, uid);
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _searchAndFilters(),
                if (list.isEmpty)
                  _emptyState()
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Latest reports',
                              style: AppText.display(
                                  size: 18, weight: FontWeight.w700)),
                        ),
                        Text('${list.length}',
                            style: const TextStyle(
                                color: AppColors.slate,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  _reportList(list, mineOpen),
                ],
              ],
            );
          },
        ),
      ),
    ]);
  }
}
