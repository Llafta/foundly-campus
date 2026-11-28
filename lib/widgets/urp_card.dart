import 'package:flutter/material.dart';

import '../services/local_store.dart';
import '../services/urp_service.dart';
import '../theme.dart';

/// Shows the user's URP (reputation points), level, history and two settings.
class UrpCard extends StatefulWidget {
  final String uid;
  const UrpCard({super.key, required this.uid});

  @override
  State<UrpCard> createState() => _UrpCardState();
}

class _UrpCardState extends State<UrpCard> {
  @override
  void initState() {
    super.initState();
    UrpService.load(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    final store = LocalStore.instance;
    return ValueListenableBuilder<int>(
      valueListenable: UrpService.total,
      builder: (context, urp, _) {
        final level = UrpService.levelFor(urp);
        final next = UrpService.nextLevel(urp);
        final progress = next == null ? 1.0 : ((urp - level.min) / (next.min - level.min)).clamp(0.0, 1.0);
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.stars_rounded, color: AppColors.amberDark, size: 30),
              const SizedBox(width: 10),
              Text('$urp URP', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const Spacer(),
              Chip(label: Text(level.name)),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress, minHeight: 8, borderRadius: BorderRadius.circular(8)),
            const SizedBox(height: 6),
            Text(next == null ? 'Top level reached!' : '${next.min - urp} points to ${next.name}',
                style: const TextStyle(color: AppColors.slate, fontSize: 12)),
            const SizedBox(height: 12),
            FutureBuilder<List<UrpEntry>>(
              future: store.urpHistory(widget.uid),
              // urp in the key: the list reloads every time the total changes
              key: ValueKey(urp),
              builder: (context, snap) {
                final list = snap.data ?? const <UrpEntry>[];
                if (list.isEmpty) {
                  return const Text('Post a report, add a photo or help someone to earn points.',
                      style: TextStyle(color: AppColors.slate, fontSize: 13));
                }
                return Column(children: [
                  for (final e in list)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        SizedBox(
                          width: 44,
                          child: Text('${e.delta > 0 ? '+' : ''}${e.delta}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: e.delta >= 0 ? Colors.green.shade700 : Colors.red.shade700)),
                        ),
                        Expanded(child: Text(e.reason, style: const TextStyle(fontSize: 13))),
                      ]),
                    ),
                ]);
              },
            ),
            const Divider(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Voice alerts (TTS)'),
              subtitle: const Text('Read new matches aloud'),
              value: store.ttsEnabled,
              onChanged: (v) async {
                await store.setTtsEnabled(v);
                if (mounted) setState(() {});
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Shake to report'),
              subtitle: const Text('Shake the phone to open a quick report'),
              value: store.shakeEnabled,
              onChanged: (v) async {
                await store.setShakeEnabled(v);
                if (mounted) setState(() {});
              },
            ),
          ]),
        );
      },
    );
  }
}
