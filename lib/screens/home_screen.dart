import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/app_notification.dart';
import '../models/report.dart';
import '../services/local_store.dart';
import '../services/location_service.dart';
import '../services/matching.dart';
import '../services/repository.dart';
import '../services/shake_detector.dart';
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
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0; // 0 Home, 1 Lost, 2 Alerts, 3 Profile  (Report is a button, not a tab)
  // Created ONCE so rebuilding never re-subscribes. Each widget that needs data
  // creates its OWN stream (demo-mode streams can only be listened to once).
  late final Stream<List<AppNotification>> _badgeStream = repo.watchNotifications();

  Timer? _netTimer;
  bool _offline = false;
  ShakeDetector? _shake;
  bool _shakeDialogOpen = false;
  int? _lastUnread; // to speak only when NEW alerts arrive

  @override
  void initState() {
    super.initState();
    _shake = ShakeDetector(onShake: _onShake)..start();
    _checkNet();
    _netTimer = Timer.periodic(const Duration(seconds: 20), (_) => _checkNet());
  }

  @override
  void dispose() {
    _netTimer?.cancel();
    _shake?.stop();
    super.dispose();
  }

  /// No internet -> show a banner that leads to the offline (Bluetooth / Wi-Fi Direct) mode.
  Future<void> _checkNet() async {
    var online = true;
    try {
      final r = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 4));
      online = r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      online = false;
    }
    if (mounted && _offline == online) setState(() => _offline = !online);
  }

  void _openOffline() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OfflineScreen()));
  }

  /// Sensor: shake the phone to open a quick report.
  Future<void> _onShake() async {
    if (!mounted || _shakeDialogOpen || !LocalStore.instance.shakeEnabled) return;
    _shakeDialogOpen = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Shake detected'),
        content: const Text('Open a quick report?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Report')),
        ],
      ),
    );
    _shakeDialogOpen = false;
    if (ok == true && mounted) await _newReport();
  }

  Widget _offlineBanner() => Material(
        color: Colors.red.shade700,
        child: InkWell(
          onTap: _openOffline,
          child: const SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                Icon(Icons.wifi_off_rounded, color: Colors.white, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text('No internet. Tap to use offline / emergency mode.',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
                Icon(Icons.chevron_right, color: Colors.white),
              ]),
            ),
          ),
        ),
      );

  Future<void> _newReport() async {
    final res = await Navigator.of(context).push<CreateResult>(
      MaterialPageRoute(builder: (_) => const ReportFormScreen()),
    );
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
        final unreadList = (snap.data ?? const <AppNotification>[]).where((n) => !n.read).toList();
        final unread = unreadList.length;
        // Voice alert (TTS) when a NEW notification arrives, not on the first load.
        if (snap.hasData) {
          if (_lastUnread != null && unread > _lastUnread! && unreadList.isNotEmpty) {
            final title = unreadList.first.title;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              TtsService.instance.speak('New alert. $title');
            });
          }
          _lastUnread = unread;
        }
        return Scaffold(
          appBar: _index == 0 ? null : AppBar(title: Text(titles[_index])),
          body: Column(children: [
            if (_offline) _offlineBanner(),
            Expanded(
              child: IndexedStack(index: _index, children: [
                ReportsTab(unread: unread, onOpenAlerts: () => setState(() => _index = 2)),
                const LostTab(),
                const NotificationsTab(),
                const ProfileTab(),
              ]),
            ),
          ]),
          bottomNavigationBar: _BottomBar(
            index: _index,
            unread: unread,
            onTab: (i) => setState(() => _index = i),
            onReport: _newReport,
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
  final VoidCallback onReport;
  const _BottomBar({required this.index, required this.unread, required this.onTab, required this.onReport});

  Widget _item(IconData icon, IconData activeIcon, String label, int i, {int badge = 0}) {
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
              style: TextStyle(fontSize: 12, fontWeight: sel ? FontWeight.w700 : FontWeight.w500, color: color)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 80,
          child: Row(children: [
            _item(Icons.home_outlined, Icons.home, 'Home', 0),
            _item(Icons.search, Icons.search, 'Lost', 1),
            Expanded(
              child: InkWell(
                onTap: onReport,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: AppColors.amber,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Color(0x40F59E0B), blurRadius: 10, offset: Offset(0, 3))],
                    ),
                    child: const Icon(Icons.add, size: 34, color: AppColors.amberDark),
                  ),
                  const SizedBox(height: 2),
                  const Text('Report',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.navy)),
                ]),
              ),
            ),
            _item(Icons.notifications_outlined, Icons.notifications, 'Alerts', 2, badge: unread),
            _item(Icons.person_outline, Icons.person, 'Profile', 3),
          ]),
        ),
      ),
    );
  }
}

class ReportsTab extends StatefulWidget {
  final int unread;
  final VoidCallback onOpenAlerts;
  const ReportsTab({super.key, required this.unread, required this.onOpenAlerts});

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
    LocationService.instance.current().then((_) {
      if (mounted) setState(() {});
    });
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
      if (_filter == 'FOUND' && r.type != ReportType.found) return false;
      if (_filter == 'NEAR' && !r.hasGps) return false;
      if (q.isNotEmpty) {
        // Search also covers the campus location (e.g. "library").
        final hay = '${r.title} ${r.description} ${r.category} ${r.location}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList(); // already newest first from the repository
    if (_filter == 'NEAR') {
      double d(Report r) => LocationService.instance.distanceTo(r.lat, r.lng) ?? double.infinity;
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
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it'))],
      ),
    );
  }

  Widget _header() {
    final name = repo.currentUser?.name ?? '?';
    return Material(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
          child: Row(children: [
            const Icon(Icons.travel_explore_rounded, size: 34, color: AppColors.navy),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Foundly', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800,color: AppColors.navy)),
            ),
            IconButton(
              tooltip: 'Offline / emergency mode',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OfflineScreen())),
              icon: const Icon(Icons.bluetooth_searching),
            ),
            IconButton(tooltip: 'Safety tips', onPressed: _guidelines, icon: const Icon(Icons.info_outline)),
            IconButton(
              tooltip: 'Notifications',
              onPressed: widget.onOpenAlerts,
              icon: Badge(
                isLabelVisible: widget.unread > 0,
                label: Text('${widget.unread}'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
            CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.navy,
              child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: Colors.white)),
            ),
            const SizedBox(width: 8),
          ]),
        ),
      ),
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;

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
          color: selected ? Colors.white : AppColors.navy,
        ),
        backgroundColor: Colors.white,
        selectedColor: AppColors.navy,
        side: BorderSide(
          color: selected ? AppColors.navy : AppColors.border,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
            if (snap.hasError) return ErrorView(message: 'Could not load reports.\n${snap.error}');
            if (!snap.hasData) return const LoadingView(message: 'Loading reports...');
            final all = snap.data!;
            // Keep a copy in SQLite so the app still shows reports without internet.
            if (!identical(all, _lastCached)) {
              _lastCached = all;
              LocalStore.instance.cacheReports(all);
            }
            final mineOpen = all.where((r) => r.ownerUid == uid && r.status == ReportStatus.open).toList();
            final list = _apply(all, uid);
            return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search items or places',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _chip('All', 'ALL'),
                    _chip('Found', 'FOUND'),
                    _chip('Nearby', 'NEAR'),
                    _chip('My Reports', 'MINE'),
                  ]),
                ),
              ),
              if (list.isEmpty)
                const SizedBox(
                  height: 260,
                  child: EmptyView(icon: Icons.inbox_outlined, message: 'Nothing here yet.\nTap + Report to add one.'),
                )
              else
                for (final r in list) ReportCard(report: r, matchScore: Matcher.bestScore(r, mineOpen)),
            ]);
          },
        ),
      ),
    ]);
  }
}
