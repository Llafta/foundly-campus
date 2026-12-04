import 'package:flutter/material.dart';

import '../config.dart';
import '../models/report.dart';
import '../services/local_si.dart';
import '../services/repository.dart';
import '../services/stt_service.dart';
import '../services/tts_service.dart';
import '../services/urp_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'report_form_screen.dart';

/// Signature TEMU voice-first flow:
/// Quick Report -> Listening -> Extract Details -> Preview -> Confirm.
class QuickReportScreen extends StatefulWidget {
  const QuickReportScreen({super.key});

  @override
  State<QuickReportScreen> createState() => _QuickReportScreenState();
}

class _QuickReportScreenState extends State<QuickReportScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  final _manual = TextEditingController();
  bool _listening = false;
  bool _saving = false;
  bool _showTypeFallback = false;
  String _transcript = '';
  String? _error;
  VoiceDraft? _draft;

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  @override
  void dispose() {
    SttService.instance.stop();
    _pulse.dispose();
    _manual.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    setState(() {
      _error = null;
      _draft = null;
    });
    final ok = await SttService.instance.start((text, isFinal) {
      if (!mounted) return;
      setState(() => _transcript = text);
      if (isFinal && text.trim().isNotEmpty) {
        _finishSpeech(text);
      }
    });
    if (!mounted) return;
    setState(() {
      _listening = ok;
      if (!ok) {
        _showTypeFallback = true;
        _error = 'Microphone unavailable here. Type a quick sentence below instead.';
      }
    });
  }

  Future<void> _stopListening() async {
    await SttService.instance.stop();
    if (!mounted) return;
    setState(() => _listening = false);
    if (_transcript.trim().isNotEmpty) {
      _finishSpeech(_transcript);
    }
  }

  void _finishSpeech(String text) {
    final clean = text.trim();
    if (clean.length < 3) {
      setState(() => _error = 'Say a bit more, e.g. "I lost my black wallet near the cafeteria."');
      return;
    }
    final draft = LocalSi.parseVoiceDraft(clean);
    setState(() {
      _listening = false;
      _draft = draft;
      _error = null;
    });
    TtsService.instance.speak(
      'Ready to post ${draft.type.toLowerCase()} report: ${draft.title} at ${draft.location}.',
    );
  }

  Future<void> _confirm() async {
    final d = _draft;
    final u = repo.currentUser;
    if (d == null || u == null || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final report = Report(
      id: '',
      type: d.type,
      ownerUid: u.uid,
      ownerName: u.name,
      category: d.category,
      title: d.title,
      description: d.description,
      location: d.location,
      eventTime: DateTime.now(),
      status: ReportStatus.open,
      handoverNote: '',
      createdAt: DateTime.now(),
    );

    final verdict = LocalSi.evaluateReport(report);
    if (verdict.spam) {
      setState(() {
        _saving = false;
        _error = verdict.reasons.join('. ');
      });
      return;
    }

    try {
      final res = await repo.createReport(report);
      await UrpService.award(u.uid, verdict.delta, 'Quick voice report');
      if (res.matches.isNotEmpty) {
        await UrpService.award(u.uid, LocalSi.pointsPerMatchFound, 'Match found');
      }
      if (!mounted) return;
      Navigator.of(context).pop(res);
    } on RepoException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editDetails() async {
    final d = _draft;
    if (d == null) return;
    final res = await Navigator.of(context).push<CreateResult>(
      MaterialPageRoute(
        builder: (_) => ReportFormScreen(
          initialType: d.type,
          initialTitle: d.title,
          initialDescription: d.description,
          initialCategory: d.category,
          initialLocation: d.location,
        ),
      ),
    );
    if (res != null && mounted) Navigator.of(context).pop(res);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        title: Text('Quick Report', style: AppText.display(size: 20)),
        backgroundColor: AppColors.offWhite,
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.auroraAmbientGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _draft == null ? _listeningView() : _previewView(_draft!),
            ),
          ),
        ),
      ),
    );
  }

  Widget _listeningView() {
    return Column(
      key: const ValueKey('listening'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Center(
          child: Image.asset(
            'assets/mascot/Penguin2_002_r1_c2.png',
            height: 112,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Tell TEMU what happened.',
          textAlign: TextAlign.center,
          style: AppText.display(size: 26),
        ),
        const SizedBox(height: 8),
        Text(
          _listening
              ? 'Listening... e.g. "I lost my black wallet near the cafeteria."'
              : 'Tap the mic and describe the item and location.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 14),
        ),
        const SizedBox(height: 28),
        Center(
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) {
              final scale = _listening ? 1.0 + (_pulse.value * 0.14) : 1.0;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 132,
                  height: 132,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.auroraGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.cyan.withValues(alpha: _listening ? 0.42 : 0.2),
                        blurRadius: _listening ? 34 : 18,
                        spreadRadius: _listening ? 6 : 0,
                      ),
                    ],
                  ),
                  child: child,
                ),
              );
            },
            child: IconButton(
              onPressed: _listening ? _stopListening : _startListening,
              icon: Icon(
                _listening ? Icons.stop_rounded : Icons.mic_rounded,
                color: Colors.white,
                size: 52,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (_listening)
          Center(
            child: TextButton.icon(
              onPressed: _stopListening,
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('Stop & Extract Details'),
            ),
          ),
        if (_transcript.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.cardShadow,
            ),
            child: Text(
              '"$_transcript"',
              style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic),
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 14),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
          ),
        ],
        const SizedBox(height: 20),
        if (!_showTypeFallback)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _showTypeFallback = true),
              child: const Text('Or type a quick sentence instead'),
            ),
          ),
        if (_showTypeFallback)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _manual,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'e.g. I lost my black wallet near the cafeteria.',
                    filled: true,
                    fillColor: AppColors.offWhite,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => _finishSpeech(_manual.text),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Extract Details'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _previewView(VoiceDraft d) {
    return Column(
      key: const ValueKey('preview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Report Preview', style: AppText.display(size: 26)),
        const SizedBox(height: 6),
        const Text(
          'TEMU extracted these details from your voice report.',
          style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 14),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TypeBadge(d.type),
                  const SizedBox(width: 8),
                  Chip(label: Text(d.category)),
                ],
              ),
              const SizedBox(height: 14),
              Text(d.title, style: AppText.display(size: 22)),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 18, color: AppColors.secondary),
                  const SizedBox(width: 6),
                  Text(d.location, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                d.description,
                style: const TextStyle(color: AppColors.onSurfaceVariant, height: 1.45),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppColors.error)),
        ],
        const SizedBox(height: 22),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            onPressed: _saving ? null : _confirm,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(_saving ? 'Submitting...' : 'Confirm Report'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _saving ? null : _editDetails,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit details'),
          ),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _saving ? null : _startListening,
          child: const Text('Speak again'),
        ),
      ],
    );
  }
}
