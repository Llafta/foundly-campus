import 'dart:async';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/report.dart';
import '../services/local_store.dart';
import '../services/nearby_service.dart';
import '../theme.dart';
import '../widgets/report_card.dart';

/// Emergency / offline mode: works with NO internet through Bluetooth + Wi-Fi Direct.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  final _nearby = NearbyService.instance;
  final _text = TextEditingController();
  StreamSubscription<void>? _sub;
  List<InboxMessage> _inbox = const [];
  List<Report> _cached = const [];

  @override
  void initState() {
    super.initState();
    _reload();
    _sub = _nearby.onIncoming.listen((_) => _reload());
  }

  Future<void> _reload() async {
    final i = await LocalStore.instance.inbox();
    final c = await LocalStore.instance.cachedReports();
    if (mounted) setState(() { _inbox = i; _cached = c; });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(String kind) async {
    final t = _text.text.trim();
    if (t.isEmpty && kind != 'SOS') return;
    final n = await _nearby.broadcast(kind, t.isEmpty ? 'I need help!' : t);
    if (!mounted) return;
    _text.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(n == 0
          ? 'Saved, but no phone is connected yet.'
          : 'Sent to $n nearby phone(s).'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final name = repo.currentUser?.name ?? '';
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('Offline / Emergency mode')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: _nearby.running,
            builder: (context, on, _) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(on ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: AppColors.navy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ValueListenableBuilder<String>(
                      valueListenable: _nearby.status,
                      builder: (_, s, __) => Text(s, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                const Text(
                  'Phones near you connect directly (Bluetooth / Wi-Fi Direct). '
                  'No internet needed. Both phones must open this screen.',
                  style: TextStyle(color: AppColors.slate, fontSize: 13),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => on ? _nearby.stop() : _nearby.start(name),
                  icon: Icon(on ? Icons.stop_circle_outlined : Icons.play_circle_outline),
                  label: Text(on ? 'Stop offline mode' : 'Start offline mode'),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                ),
                ValueListenableBuilder<Map<String, String>>(
                  valueListenable: _nearby.peers,
                  builder: (_, p, __) => p.isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Wrap(spacing: 6, children: [
                            for (final n in p.values) Chip(avatar: const Icon(Icons.phone_android, size: 16), label: Text(n)),
                          ]),
                        ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            maxLength: 200,
            decoration: const InputDecoration(
              hintText: 'Message to nearby phones',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
          ),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _send('MSG'),
                icon: const Icon(Icons.send_rounded),
                label: const Text('Send'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _send('SOS'),
                icon: const Icon(Icons.sos_rounded),
                label: const Text('SOS'),
                style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              ),
            ),
          ]),
          const SizedBox(height: 22),
          const Text('Offline inbox', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 8),
          if (_inbox.isEmpty)
            const Text('No offline messages yet.', style: TextStyle(color: AppColors.slate))
          else
            for (final m in _inbox)
              Card(
                child: ListTile(
                  leading: Icon(
                    m.kind == 'SOS' ? Icons.warning_amber_rounded : Icons.chat_bubble_outline,
                    color: m.kind == 'SOS' ? Colors.red.shade700 : AppColors.navy,
                  ),
                  title: Text(m.text),
                  subtitle: Text('${m.incoming ? 'From' : 'To all, by'} ${m.sender} - '
                      '${m.at.hour.toString().padLeft(2, '0')}:${m.at.minute.toString().padLeft(2, '0')}'),
                ),
              ),
          const SizedBox(height: 22),
          const Text('Saved reports (last online sync)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 8),
          if (_cached.isEmpty)
            const Text('Nothing saved yet. Open the Home tab once while online.',
                style: TextStyle(color: AppColors.slate))
          else
            for (final r in _cached.take(20)) ReportCard(report: r),
        ],
      ),
    );
  }
}
