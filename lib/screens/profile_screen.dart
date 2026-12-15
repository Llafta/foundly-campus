import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../l10n.dart';
import '../models/report.dart';
import '../services/local_store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';
import '../widgets/urp_card.dart';

class ProfileTab extends StatefulWidget {
  final ValueChanged<bool>? onGuestAccountAction;

  const ProfileTab({super.key, this.onGuestAccountAction});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final Stream<List<Report>> _stream = repo.watchReports();

  Future<void> _contactSupport() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'support@foundly.app',
      queryParameters: {'subject': 'Foundly Campus support'},
    );
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final user = repo.currentUser;
    if (user == null) return _guestProfile(context);

    return StreamBuilder<List<Report>>(
      stream: _stream,
      builder: (context, snapshot) {
        final reports = (snapshot.data ?? const <Report>[])
            .where((report) => report.ownerUid == user.uid)
            .toList();
        final lost = reports.where((report) => report.isLost).length;
        final found = reports.where((report) => !report.isLost).length;
        final resolved = reports
            .where((report) => report.status == ReportStatus.resolved)
            .length;
        final s = AppStrings.of(context);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _accountHeader(user.name, user.email),
            const SizedBox(height: 12),
            UrpCard(uid: user.uid),
            const SizedBox(height: 12),
            Row(children: [
              _stat(context, '$lost', s.lost),
              const SizedBox(width: 8),
              _stat(context, '$found', s.found),
              const SizedBox(width: 8),
              _stat(context, '$resolved', s.resolved),
            ]),
            const SizedBox(height: 20),
            Text(s.preferences, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _preferences(),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _contactSupport,
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: Text(s.support),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: repo.signOut,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: Text(s.signOut),
                ),
              ),
            ]),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: Text(s.myReports,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              if (reports.isNotEmpty)
                Text('${reports.length}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.slate,
                        )),
            ]),
            const SizedBox(height: 10),
            if (snapshot.hasError)
              ErrorView(message: '${s.couldNotLoadHistory}\n${snapshot.error}')
            else if (!snapshot.hasData)
              const Padding(
                padding: EdgeInsets.all(24),
                child: LoadingView(),
              )
            else if (reports.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: EmptyView(
                  icon: Icons.history_rounded,
                  message: s.noReportsHistory,
                ),
              )
            else
              for (final report in reports) ReportCard(report: report),
          ],
        );
      },
    );
  }

  Widget _guestProfile(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final s = AppStrings.of(context);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          color: AppColors.temuNavy,
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: SafeArea(
            bottom: false,
            child: Row(children: [
              Image.asset(
                'assets/images/TEMU Orbit Emblem Header.png',
                width: 108,
                height: 36,
                fit: BoxFit.contain,
                semanticLabel: 'TEMU',
              ),
              const Spacer(),
              const Icon(Icons.location_on_outlined,
                  color: Colors.white70, size: 16),
              const SizedBox(width: 4),
              const Text('North Campus',
                  style: TextStyle(color: Colors.white, fontSize: 12)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('As Guest',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _guestCard(
                  child: Column(children: [
                    Row(children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.offWhite,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.temuBorder),
                        ),
                        child: const Icon(Icons.person_outline_rounded,
                            color: AppColors.temuNavy, size: 25),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text('Guest',
                                    style: AppText.display(
                                        size: 17, weight: FontWeight.w700)),
                              ]),
                              const SizedBox(height: 4),
                              const Text(
                                'Sign in to claim items and sync reports',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: AppColors.slate,
                                    fontSize: 11,
                                    height: 1.35),
                              ),
                            ]),
                      ),
                    ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                widget.onGuestAccountAction?.call(false),
                            icon: const Icon(Icons.login_rounded, size: 16),
                            label: Text(s.signIn),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              backgroundColor: const Color(0xFF0061A7),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                widget.onGuestAccountAction?.call(true),
                            icon: const Icon(Icons.person_add_alt_1_rounded,
                                size: 15),
                            label: Text(s.createAccount),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              textStyle: const TextStyle(fontSize: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ]),
                  ]),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _guestStat('0', s.lost == 'Lost' ? 'Total Reports' : 'Total Laporan')),
                  const SizedBox(width: 8),
                  Expanded(child: _guestStat('0', s.resolved == 'Resolved' ? 'Returned' : 'Dikembalikan')),
                  const SizedBox(width: 8),
                  Expanded(child: _guestStat('0', s.lost == 'Lost' ? 'Active Case' : 'Kasus Aktif')),
                ]),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child: Text(s.myReports,
                        style: textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),

                ]),
                _guestCard(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2_outlined,
                            color: AppColors.temuNavy, size: 26),
                        const SizedBox(height: 8),
                        const Text('No saved reports yet',
                            style: TextStyle(
                                color: AppColors.temuNavy,
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                        const SizedBox(height: 4),
                        const Text(
                          'Sign in or create an account to save reports and track handovers.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.slate,
                              fontSize: 11,
                              height: 1.4),
                        ),
                      ]),
                ),
                const SizedBox(height: 16),
                Text(s.campusGuidelines,
                    style: textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                _guestCard(
                  child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    _GuidelineRow(
                        icon: Icons.place_outlined,
                        text: 'Meet in a public campus place.'),
                    SizedBox(height: 11),
                    _GuidelineRow(
                        icon: Icons.fact_check_outlined,
                        text: 'Ask for details only the owner knows.'),
                    SizedBox(height: 11),
                    _GuidelineRow(
                        icon: Icons.lock_outline,
                        text: 'Never post serial or ID numbers publicly.'),
                  ]),
                ),
                const SizedBox(height: 10),
                _guestCard(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _contactSupport,
                    child: const Row(children: [
                      Icon(Icons.support_agent_rounded,
                          color: AppColors.temuCyan, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Contact Campus Support Desk',
                            style: TextStyle(
                                color: AppColors.temuNavy,
                                fontWeight: FontWeight.w600,
                                fontSize: 12)),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          color: AppColors.slate, size: 20),
                    ]),
                  ),
                ),
              ]),
        ),
      ],
    );
  }

  Widget _guestCard({required Widget child}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.temuBorder),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0A0B2545),
                  blurRadius: 12,
                  offset: Offset(0, 3))
            ]),
        child: child,
      );

  Widget _guestStat(String value, String label) => _guestCard(
          child: Column(children: [
        Text(value,
            style: AppText.display(
                size: 21, weight: FontWeight.w800, color: AppColors.temuNavy)),
        const SizedBox(height: 3),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: AppColors.slate, fontSize: 10, height: 1.2)),
      ]));

  Widget _accountHeader(String name, String email) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          const CircleAvatar(
            radius: 25,
            backgroundColor: AppColors.darkNavy,
            child: Icon(Icons.person_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(size: 18, weight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.slate,
                      )),
            ]),
          ),
          const SizedBox(width: 8),
          Text(repo.isDemo ? 'DEMO' : 'LIVE',
              style: const TextStyle(
                color: AppColors.secondary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              )),
        ]),
      );

  Widget _preferences() {
    final store = LocalStore.instance;
    final s = AppStrings.of(context);
    final scope = AppLocaleScope.of(context);
    final isId = (scope?.locale ?? 'en') == 'id';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: [
        SwitchListTile(
          secondary: const Icon(Icons.volume_up_outlined),
          title: Text(s.voiceAlerts),
          subtitle: Text(s.voiceAlertsSubtitle),
          value: store.ttsEnabled,
          onChanged: (value) async {
            await store.setTtsEnabled(value);
            if (mounted) setState(() {});
          },
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
        SwitchListTile(
          secondary: const Icon(Icons.language_rounded),
          title: Text(s.language),
          subtitle: Text(s.languageSubtitle),
          value: isId,
          onChanged: (value) async {
            await scope?.setLocale(value ? 'id' : 'en');
            if (mounted) setState(() {});
          },
        ),
      ]),
    );
  }

  Widget _stat(BuildContext context, String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(children: [
            Text(value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.darkNavy,
                      fontWeight: FontWeight.w800,
                    )),
            const SizedBox(height: 2),
            Text(label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.slate,
                    )),
          ]),
        ),
      );
}

class _GuidelineRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _GuidelineRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: AppColors.temuCyan, size: 19),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppColors.temuNavy, fontSize: 13, height: 1.4))),
      ]);
}
