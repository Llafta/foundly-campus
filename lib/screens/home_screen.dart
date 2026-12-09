import 'package:flutter/material.dart';

import '../config.dart';
import '../models/app_notification.dart';
import '../models/report.dart';
import '../services/location_service.dart';
import '../services/local_store.dart';
import '../services/matching.dart';
import '../services/repository.dart';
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
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge'),
            child: Icon(sel ? activeIcon : icon, color: color),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  color: color)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    const navHeight = 80.0;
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
                                    label: 'Report Lost',
                                    subtitle: 'Find missing item',
                                    icon: Icons.search_rounded,
                                    color: const Color(0xFFBE123C),
                                    iconColor: Colors.white,
                                    onTap: () => onReport(ReportType.lost),
                                  ),
                                  const SizedBox(width: 48),
                                  _reportChoice(
                                    label: 'Report Found',
                                    subtitle: 'Return an item',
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
                    _item(Icons.search, Icons.search, 'Lost', 1),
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
                              const Text('Report',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.darkNavy)),
                            ]),
                      ),
                    ),
                    _item(Icons.notifications_outlined, Icons.notifications,
                        'Alerts', 2,
                        badge: unread),
                    _item(Icons.person_outline, Icons.person, 'Profile', 3),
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
    final name = repo.currentUser?.name ?? 'Guest';
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final searchField = TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search items or places',
        prefixIcon: const Icon(Icons.search, color: AppColors.secondary),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 9),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.darkNavy, width: 1.5),
        ),
      ),
    );

    final utilities = [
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
      CircleAvatar(
        radius: 17,
        backgroundColor: AppColors.darkNavy,
        child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
            style: const TextStyle(color: Colors.white)),
      ),
    ];

    return Material(
      color: AppColors.offWhite,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 10, 10),
          child: landscape
              ? Row(
                  children: [
                    Image.asset('assets/images/temu_launch_stitch_logo.png',
                        width: 34, height: 34, fit: BoxFit.contain),
                    const SizedBox(width: 6),
                    const Text('TEMU',
                        style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: AppColors.darkNavy)),
                    const SizedBox(width: 12),
                    Expanded(child: SizedBox(height: 42, child: searchField)),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 220,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: [
                          _chip('All', 'ALL'),
                          _chip('Lost', 'LOST'),
                          _chip('Found', 'FOUND'),
                          if (!widget.isGuest) ...[
                            _chip('Nearby', 'NEAR'),
                            _chip('My Reports', 'MINE'),
                          ],
                        ]),
                      ),
                    ),
                    ...utilities,
                  ],
                )
              : Row(
                  children: [
                    Image.asset('assets/images/temu_launch_stitch_logo.png',
                        width: 38, height: 38, fit: BoxFit.contain),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text('TEMU',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.darkNavy,
                              letterSpacing: 1)),
                    ),
                    IconButton(
                      tooltip: 'Nearby / emergency mode',
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const OfflineScreen())),
                      icon: const Icon(Icons.radar, color: AppColors.darkNavy),
                    ),
                    ...utilities,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;
    final activeColor =
        value == 'ALL' ? AppColors.darkNavy : AppColors.secondary;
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
            color: selected ? Colors.white : AppColors.darkNavy),
        backgroundColor: Colors.white,
        selectedColor: activeColor,
        side: BorderSide(color: selected ? activeColor : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      ),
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
            if (snap.hasError)
              return ErrorView(
                  message: 'Could not load reports.\n${snap.error}');
            if (!snap.hasData)
              return const LoadingView(message: 'Loading reports...');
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
                  if (MediaQuery.orientationOf(context) !=
                      Orientation.landscape) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                      child: SizedBox(
                        height: 48,
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search items or places',
                            prefixIcon: const Icon(Icons.search,
                                color: AppColors.secondary),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 13),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(
                                  color: AppColors.darkNavy, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: [
                          _chip('All', 'ALL'),
                          _chip('Lost', 'LOST'),
                          _chip('Found', 'FOUND'),
                          if (!widget.isGuest) ...[
                            _chip('Nearby', 'NEAR'),
                            _chip('My Reports', 'MINE'),
                          ],
                        ]),
                      ),
                    ),
                  ],
                  if (list.isEmpty)
                    SizedBox(
                      height: 330,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 180,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                    width: 200,
                                    height: 150,
                                    decoration: BoxDecoration(
                                        color: const Color(0xFFD6EFFF),
                                        borderRadius:
                                            BorderRadius.circular(90))),
                                const Positioned(
                                    left: 62,
                                    top: 20,
                                    child: Icon(Icons.auto_awesome,
                                        color: Color(0xFF0096FF), size: 19)),
                                const Positioned(
                                    right: 58,
                                    bottom: 24,
                                    child: Icon(Icons.search,
                                        color: Color(0xFFEAB308), size: 27)),
                                Image.asset(
                                    'assets/mascot/Penguin2_002_r1_c2.png',
                                    height: 168,
                                    fit: BoxFit.contain),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text('Nothing here yet.',
                              style: TextStyle(
                                  color: AppColors.darkNavy,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 5),
                          const Text('Tap + Report to add one.',
                              style: TextStyle(
                                  color: AppColors.slate, fontSize: 14)),
                        ],
                      ),
                    )
                  else ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                      child: Row(children: [
                        Expanded(
                            child: Text(
                                'Showing ${list.length} ${_filter == 'FOUND' ? 'found' : ''} items',
                                style: const TextStyle(
                                    color: AppColors.darkNavy,
                                    fontWeight: FontWeight.w700))),
                        const Icon(Icons.tune_rounded,
                            color: Color(0xFF0096FF), size: 18),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Row(children: [
                        Expanded(
                            child: Text('Fresh finds & lost around you',
                                style: TextStyle(
                                    color: AppColors.darkNavy,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800))),
                        SizedBox(
                            width: 28,
                            height: 28,
                            child: Image.asset(
                                'assets/mascot/Penguin2_002_r1_c2.png',
                                fit: BoxFit.contain)),
                        SizedBox(width: 6),
                        Text('See all',
                            style: TextStyle(
                                color: Color(0xFF0096FF),
                                fontWeight: FontWeight.w700)),
                      ]),
                    ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final landscape = MediaQuery.orientationOf(context) ==
                            Orientation.landscape;
                        final columns =
                            landscape && constraints.maxWidth > 600 ? 3 : 2;
                        final cardWidth =
                            (constraints.maxWidth - 24 - (columns - 1) * 8) /
                                columns;
                        final cardHeight = cardWidth / 0.72;
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: list.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            mainAxisExtent: cardHeight.clamp(300.0, 390.0),
                          ),
                          itemBuilder: (context, index) => ReportCard(
                            report: list[index],
                            onSignIn: () => widget.onSignIn?.call(false),
                            matchScore:
                                Matcher.bestScore(list[index], mineOpen),
                          ),
                        );
                      },
                    ),
                  ],
                ]);
          },
        ),
      ),
    ]);
  }
}
