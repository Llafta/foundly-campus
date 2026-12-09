import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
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

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _accountHeader(user.name, user.email),
            const SizedBox(height: 12),
            UrpCard(uid: user.uid),
            const SizedBox(height: 12),
            Row(children: [
              _stat(context, '$lost', 'Lost'),
              const SizedBox(width: 8),
              _stat(context, '$found', 'Found'),
              const SizedBox(width: 8),
              _stat(context, '$resolved', 'Resolved'),
            ]),
            const SizedBox(height: 20),
            Text('Preferences', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _preferences(),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _contactSupport,
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: const Text('Support'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: repo.signOut,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sign out'),
                ),
              ),
            ]),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: Text('My reports',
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
              ErrorView(message: 'Could not load history.\n${snapshot.error}')
            else if (!snapshot.hasData)
              const Padding(
                padding: EdgeInsets.all(24),
                child: LoadingView(),
              )
            else if (reports.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: EmptyView(
                  icon: Icons.history_rounded,
                  message: 'Your reports will appear here.',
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
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          color: AppColors.temuNavy,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: SafeArea(
            bottom: false,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Image.asset('assets/images/TEMU Orbit Emblem Header.png',
                    width: 112,
                    height: 34,
                    fit: BoxFit.contain,
                    semanticLabel: 'TEMU'),
                const Spacer(),
                const Icon(Icons.location_on_outlined,
                    color: Colors.white70, size: 17),
                const SizedBox(width: 4),
                const Text('North Campus',
                    style: TextStyle(color: Colors.white, fontSize: 12)),
              ]),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(20)),
                child: const Text('BROWSING AS GUEST',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .7)),
              ),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _guestCard(
                child: Row(children: [
              const CircleAvatar(
                  radius: 27,
                  backgroundColor: Color(0xFFE8F4FF),
                  child: Icon(Icons.person_rounded,
                      color: AppColors.temuNavy, size: 28)),
              const SizedBox(width: 13),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Guest User',
                        style:
                            AppText.display(size: 19, weight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text('Browsing sample campus reports',
                        style: TextStyle(color: AppColors.slate, fontSize: 12)),
                  ])),
              const Icon(Icons.verified_user_outlined,
                  color: AppColors.temuCyan, size: 22),
            ])),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: FilledButton(
                      onPressed: () => widget.onGuestAccountAction?.call(false),
                      child: const Text('Sign In'))),
              const SizedBox(width: 10),
              Expanded(
                  child: OutlinedButton(
                      onPressed: () => widget.onGuestAccountAction?.call(true),
                      child: const Text('Create Account'))),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: _guestStat('0', 'Total Reports')),
              const SizedBox(width: 8),
              Expanded(child: _guestStat('0', 'Returned')),
              const SizedBox(width: 8),
              Expanded(child: _guestStat('0', 'Active Case')),
            ]),
            const SizedBox(height: 22),
            Text('My Reports',
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _guestCard(
                child: const Row(children: [
              Icon(Icons.inventory_2_outlined,
                  color: AppColors.temuCyan, size: 26),
              SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Your reports will appear here',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.temuNavy)),
                    SizedBox(height: 4),
                    Text('Sign in to create and track reports.',
                        style: TextStyle(color: AppColors.slate, fontSize: 12)),
                  ])),
            ])),
            const SizedBox(height: 20),
            Text('Campus Lost & Found Guidelines',
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _guestCard(
                child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  _GuidelineRow(
                      icon: Icons.place_outlined,
                      text: 'Meet in a public campus place.'),
                  SizedBox(height: 12),
                  _GuidelineRow(
                      icon: Icons.fact_check_outlined,
                      text: 'Ask for details only the owner knows.'),
                  SizedBox(height: 12),
                  _GuidelineRow(
                      icon: Icons.lock_outline,
                      text: 'Never post serial or ID numbers publicly.'),
                ])),
            const SizedBox(height: 18),
            OutlinedButton.icon(
                onPressed: _contactSupport,
                icon: const Icon(Icons.support_agent_rounded),
                label: const Text('Contact Campus Support Desk')),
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: [
        SwitchListTile(
          secondary: const Icon(Icons.volume_up_outlined),
          title: const Text('Voice alerts'),
          subtitle: const Text('Read new matches aloud'),
          value: store.ttsEnabled,
          onChanged: (value) async {
            await store.setTtsEnabled(value);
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
