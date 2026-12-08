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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryContainer,
                child: Icon(Icons.person_outline_rounded,
                    color: AppColors.darkNavy, size: 28),
              ),
              const SizedBox(height: 16),
              Text('Browsing as Guest',
                  style: AppText.display(size: 23, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text(
                'Explore sample campus reports. Sign in to post an item or verify a claim.',
                style: TextStyle(
                    color: AppColors.slate, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => widget.onGuestAccountAction?.call(false),
                  child: const Text('Sign In'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => widget.onGuestAccountAction?.call(true),
                  child: const Text('Create Account'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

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
