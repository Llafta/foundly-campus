import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config.dart';
import '../constants.dart';
import '../models/report.dart';
import '../services/image_service.dart';
import '../services/local_store.dart';
import '../services/local_si.dart';
import '../services/location_service.dart';
import '../services/repository.dart';
import '../services/stt_service.dart';
import '../services/urp_service.dart';
import '../theme.dart';
import '../utils.dart';

class ReportFormScreen extends StatefulWidget {
  final String initialType;
  final String? initialTitle;
  final String? initialDescription;
  final String? initialCategory;
  final String? initialLocation;
  const ReportFormScreen({
    super.key,
    this.initialType = ReportType.lost,
    this.initialTitle,
    this.initialDescription,
    this.initialCategory,
    this.initialLocation,
  });

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _note = TextEditingController();
  final _private = TextEditingController();
  final _verificationQuestions =
      List.generate(3, (_) => TextEditingController());
  final _verificationAnswers = List.generate(3, (_) => TextEditingController());

  late String _type;
  String? _category;
  String? _location;
  DateTime _time = DateTime.now();

  bool _chipError = false;
  bool _saving = false;
  String? _error;

  // Camera + on-device AI, microphone (STT) and GPS
  Uint8List? _photoBytes;
  String _photoB64 = '';
  List<String> _labels = [];
  double? _lat;
  double? _lng;
  bool _labeling = false;
  bool _listening = false;
  bool _locating = false;
  String? _toolMsg;

  Future<void> _takePhoto(ImageSource source) async {
    setState(() {
      _labeling = true;
      _toolMsg = null;
    });
    try {
      final p = await ImageService.instance.pick(source);
      if (p == null || !mounted) return;
      final suggestion = LocalSi.suggestCategory(p.labels);
      setState(() {
        _photoBytes = p.bytes;
        _photoB64 = p.base64;
        _labels = p.labels;
        if (_category == null && suggestion != null) {
          _category = suggestion;
          _chipError = false;
        }
        _toolMsg = p.labels.isEmpty
            ? 'Photo added. The on-device AI found no clear object.'
            : 'On-device AI sees: ${p.labels.take(4).join(', ')}'
                '${suggestion != null ? '. Category set to $suggestion.' : '.'}';
      });
    } catch (e) {
      if (mounted) setState(() => _toolMsg = 'Could not use the camera: $e');
    } finally {
      if (mounted) setState(() => _labeling = false);
    }
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await SttService.instance.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final base = _desc.text.trim();
    final ok = await SttService.instance.start((text, isFinal) {
      if (!mounted) return;
      setState(() {
        final joined = base.isEmpty ? text : '$base $text';
        _desc.text = joined.length > 500 ? joined.substring(0, 500) : joined;
        if (isFinal) {
          final draft = LocalSi.parseVoiceDraft(text);
          _title.text = draft.title;
          _desc.text = draft.description;
          if (kCategories.contains(draft.category)) _category = draft.category;
          if (kLocations.contains(draft.location)) _location = draft.location;
          _chipError = false;
          _listening = false;
        }
      });
    });
    if (!mounted) return;
    setState(() {
      _listening = ok;
      if (!ok)
        _toolMsg =
            'Microphone or speech service is not available (check the permission).';
    });
  }

  Future<void> _getGps() async {
    setState(() {
      _locating = true;
      _toolMsg = null;
    });
    final p = await LocationService.instance.current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (p == null) {
        _toolMsg =
            'GPS unavailable. Turn on location and allow the permission.';
      } else {
        _lat = p.latitude;
        _lng = p.longitude;
        _toolMsg = 'GPS attached (accuracy about ${p.accuracy.round()} m).';
      }
    });
  }

  Widget _aiTools() {
    final tint = _type == ReportType.lost
        ? const Color(0xFFEFF6FF)
        : const Color(0xFFFFFBEB);
    final accent = _type == ReportType.lost
        ? const Color(0xFF0096FF)
        : const Color(0xFFEAB308);

    Widget action(
        {required IconData icon,
        required String label,
        required VoidCallback? onTap}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Material(
            color: tint,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 72,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: accent, size: 22),
                    const SizedBox(height: 5),
                    Text(label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFF0B2545),
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(children: [
          action(
              icon: Icons.photo_camera_outlined,
              label: 'Take Photo',
              onTap: _labeling ? null : () => _takePhoto(ImageSource.camera)),
          action(
              icon: Icons.photo_library_outlined,
              label: 'Gallery',
              onTap: _labeling ? null : () => _takePhoto(ImageSource.gallery)),
          action(
              icon:
                  _lat != null ? Icons.location_on_outlined : Icons.my_location,
              label: _locating ? 'Locating' : 'Use GPS',
              onTap: _locating ? null : _getGps),
        ]),
        if (_labeling)
          const Padding(
              padding: EdgeInsets.only(top: 10),
              child: LinearProgressIndicator()),
        if (_photoBytes != null)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_photoBytes!,
                      height: 150, width: double.infinity, fit: BoxFit.cover))),
        if (_labels.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                  spacing: 6,
                  children: [for (final l in _labels) Chip(label: Text(l))])),
        if (_toolMsg != null)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_toolMsg!,
                  style:
                      const TextStyle(color: Color(0xFF64748B), fontSize: 12))),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    if (widget.initialTitle != null) _title.text = widget.initialTitle!;
    if (widget.initialDescription != null)
      _desc.text = widget.initialDescription!;
    if (widget.initialCategory != null &&
        kCategories.contains(widget.initialCategory)) {
      _category = widget.initialCategory;
    }
    if (widget.initialLocation != null &&
        kLocations.contains(widget.initialLocation)) {
      _location = widget.initialLocation;
    }
  }

  @override
  void dispose() {
    SttService.instance.stop();
    _title.dispose();
    _desc.dispose();
    _note.dispose();
    _private.dispose();
    for (final c in [..._verificationQuestions, ..._verificationAnswers]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _time,
      firstDate: DateTime.now().subtract(
        const Duration(days: 60),
      ),
      lastDate: DateTime.now(),
    );

    if (d == null || !mounted) return;

    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_time),
    );

    if (t == null || !mounted) return;

    var picked = DateTime(
      d.year,
      d.month,
      d.day,
      t.hour,
      t.minute,
    );

    if (picked.isAfter(DateTime.now())) {
      picked = DateTime.now();
    }

    setState(() => _time = picked);
  }

  Future<void> _submit() async {
    final ok = _formKey.currentState!.validate();

    setState(() {
      _chipError = _category == null || _location == null;
    });

    if (!ok || _chipError) return;
    if (_type == ReportType.found &&
        [..._verificationQuestions, ..._verificationAnswers]
            .any((c) => c.text.trim().isEmpty)) {
      setState(() => _error =
          'Complete all three private ownership questions and answers.');
      return;
    }

    final u = repo.currentUser;
    if (u == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final draft = Report(
        id: '',
        type: _type,
        ownerUid: u.uid,
        ownerName: u.name,
        category: _category!,
        title: _title.text,
        description: _desc.text,
        location: _location!,
        eventTime: _time,
        status: ReportStatus.open,
        handoverNote: _note.text,
        createdAt: DateTime.now(),
        lat: _lat,
        lng: _lng,
        imageLabels: _labels,
        photoThumb: _photoB64,
      );

      // Local SI (on-device) judges the report first: reward or spam penalty.
      final cached = await LocalStore.instance.cachedReports();
      final verdict = LocalSi.evaluateReport(
        draft,
        mine: cached.where((c) => c.ownerUid == u.uid),
      );
      if (verdict.spam) {
        await UrpService.award(
            u.uid, verdict.delta, 'Spam blocked: ${verdict.reasons.first}');
        if (mounted) {
          setState(() => _error =
              'Local SI blocked this report (${verdict.reasons.join(', ')}). '
                  '${verdict.delta} URP. Please fix it and try again.');
        }
        return;
      }

      final res = await repo.createReport(
        draft,
        privateDetail: _type == ReportType.lost ? _private.text : '',
        verificationQuestions:
            _verificationQuestions.map((c) => c.text).toList(),
        verificationAnswers: _verificationAnswers.map((c) => c.text).toList(),
      );

      await UrpService.award(u.uid, verdict.delta, verdict.reasons.join(', '));
      if (res.matches.isNotEmpty) {
        await UrpService.award(u.uid, LocalSi.pointsPerMatchFound,
            '${res.matches.length} possible match(es) found');
      }

      if (!mounted) return;

      Navigator.of(context).pop(res);
    } on RepoException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = 'Something went wrong: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: const Color(0xFF0B2545),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/temu_symbol.png', width: 30, height: 30),
            const SizedBox(width: 7),
            const Text('TEMU',
                style: TextStyle(
                    color: Color(0xFF0B2545),
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1)),
          ],
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Report a',
                            style: TextStyle(
                                color: Color(0xFF0B2545),
                                fontSize: 30,
                                fontWeight: FontWeight.w900)),
                        Text(
                          _type == ReportType.lost ? 'Lost Item' : 'Found Item',
                          style: TextStyle(
                            color: _type == ReportType.lost
                                ? const Color(0xFF0096FF)
                                : const Color(0xFFEAB308),
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _type == ReportType.lost
                              ? 'Tell us a little about what went missing so we can help you find it.'
                              : 'Tell us a little about what you found so we can help reunite it.',
                          style: const TextStyle(
                              color: Color(0xFF52637A),
                              fontSize: 14,
                              height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 112,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 104,
                          height: 90,
                          decoration: BoxDecoration(
                            color: _type == ReportType.lost
                                ? const Color(0xFFD6EFFF)
                                : const Color(0xFFFFF4CC),
                            borderRadius:
                                const BorderRadius.all(Radius.circular(48)),
                          ),
                        ),
                        Image.asset(
                          _type == ReportType.lost
                              ? 'assets/mascot/Penguin2_002_r1_c2.png'
                              : 'assets/mascot/Penguin2_009_r3_c3.png',
                          height: 112,
                          fit: BoxFit.contain,
                        ),
                        const Positioned(
                            right: 0,
                            top: 8,
                            child: Icon(Icons.auto_awesome,
                                color: Color(0xFFEAB308), size: 18)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border)),
                child: Row(children: [
                  Icon(_listening ? Icons.graphic_eq : Icons.mic_none,
                      color: AppColors.darkNavy),
                  const SizedBox(width: 12),
                  const Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Describe it by voice',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.darkNavy)),
                        Text(
                            'Speech fills the description. Review and edit before posting.',
                            style:
                                TextStyle(fontSize: 12, color: AppColors.slate))
                      ])),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                      onPressed: _toggleMic,
                      child: Text(_listening ? 'Stop' : 'Speak')),
                ]),
              ),
              const SizedBox(height: 14),
              if (_type == ReportType.found)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: const Color(0xFFD6EFFF)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x100B2545),
                          blurRadius: 18,
                          offset: Offset(0, 6))
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Icon(Icons.photo_library_outlined,
                            color: _type == ReportType.lost
                                ? const Color(0xFF0096FF)
                                : const Color(0xFFEAB308)),
                        const SizedBox(width: 8),
                        const Text('Add Evidence',
                            style: TextStyle(
                                color: Color(0xFF0B2545),
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 4),
                      const Text('Help others recognize the item.',
                          style: TextStyle(
                              color: Color(0xFF64748B), fontSize: 13)),
                      const SizedBox(height: 14),
                      _aiTools(),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _type == ReportType.lost
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: _type == ReportType.lost
                                  ? const Color(0xFFD6EFFF)
                                  : const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Icon(Icons.sell_outlined,
                                  color: _type == ReportType.lost
                                      ? const Color(0xFF0096FF)
                                      : const Color(0xFFEAB308)),
                              const SizedBox(width: 8),
                              const Text('Item Information',
                                  style: TextStyle(
                                      color: Color(0xFF0B2545),
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                            ]),
                            const SizedBox(height: 14),
                            _sectionTitle('Category', required: true),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _category,
                              decoration:
                                  _dropdownDecoration(Icons.category_outlined),
                              hint: const Text('Choose a category'),
                              items: kCategories
                                  .map((c) => DropdownMenuItem(
                                      value: c, child: Text(c)))
                                  .toList(),
                              onChanged: (value) => setState(() {
                                _category = value;
                                _chipError = false;
                              }),
                            ),
                            const SizedBox(height: 14),
                            _sectionTitle('Item Title', required: true),
                            const SizedBox(height: 8),
                            _minimalField(
                              controller: _title,
                              hint: 'e.g. Black Sony headphones',
                              icon: Icons.edit_outlined,
                              maxLength: 80,
                              textInputAction: TextInputAction.next,
                              validator: (v) => v == null || v.trim().length < 3
                                  ? 'At least 3 characters'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            _sectionTitle('Description', required: true),
                            const SizedBox(height: 8),
                            _minimalField(
                              controller: _desc,
                              hint: _type == ReportType.lost
                                  ? 'e.g. Left near the window seats. Matte black pair with a blue case.'
                                  : 'e.g. Found near the court. Brown leather key fob with a car logo.',
                              maxLength: 300,
                              maxLines: 3,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppColors.outlineVariant
                                  .withValues(alpha: 0.4)),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Icon(Icons.location_on_outlined,
                                  color: _type == ReportType.lost
                                      ? const Color(0xFF0096FF)
                                      : const Color(0xFFEAB308)),
                              const SizedBox(width: 8),
                              Text(
                                  _type == ReportType.lost
                                      ? 'Loss Details'
                                      : 'Found Details',
                                  style: const TextStyle(
                                      color: Color(0xFF0B2545),
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                            ]),
                            const SizedBox(height: 14),
                            _sectionTitle(
                                _type == ReportType.lost
                                    ? 'Last seen at'
                                    : 'Where did you find it?',
                                required: true),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _location,
                              decoration:
                                  _dropdownDecoration(Icons.place_outlined),
                              hint: const Text('Choose a location'),
                              items: kLocations
                                  .map((l) => DropdownMenuItem(
                                      value: l, child: Text(l)))
                                  .toList(),
                              onChanged: (value) => setState(() {
                                _location = value;
                                _chipError = false;
                              }),
                            ),
                            if (_chipError)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                    'Please choose a category and a location.',
                                    style: TextStyle(
                                        color: cs.error, fontSize: 12)),
                              ),
                            const SizedBox(height: 14),
                            _sectionTitle(_type == ReportType.lost
                                ? 'When did you lose it?'
                                : 'When did you find it?'),
                            const SizedBox(height: 8),
                            _timeCard(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle('Handover'),
                      const SizedBox(height: 14),
                      _minimalField(
                        controller: _note,
                        hint: 'Handover note',
                        maxLength: 200,
                        maxLines: 3,
                        helperText: 'Suggest a safe, public place.',
                      ),
                      const SizedBox(height: 34),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4CC),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: const Color(0xFFEAB308)
                                  .withValues(alpha: 0.45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Ownership check',
                                style: TextStyle(
                                    color: Color(0xFF0B2545),
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            Text(
                              'Add three questions about details only the owner would know. Answers stay private; claimants see the questions only.',
                              style: const TextStyle(
                                  color: Color(0xFF475569),
                                  fontSize: 13,
                                  height: 1.4),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < 3; i++) ...[
                              _minimalField(
                                  controller: _verificationQuestions[i],
                                  hint: 'Question ${i + 1}',
                                  icon: Icons.help_outline,
                                  maxLength: 100,
                                  maxLines: 1),
                              const SizedBox(height: 8),
                              _minimalField(
                                  controller: _verificationAnswers[i],
                                  hint: 'Private answer ${i + 1}',
                                  icon: Icons.lock_outline,
                                  maxLength: 100,
                                  maxLines: 1),
                            ],
                          ],
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 12,
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: cs.error,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 58,
                        child: FilledButton.icon(
                          onPressed: _saving ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: _type == ReportType.lost
                                ? const Color(0xFF0B2545)
                                : const Color(0xFFEAB308),
                            disabledBackgroundColor: AppColors.navy.withValues(
                              alpha: 0.5,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          icon: _saving
                              ? const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.send_rounded,
                                  color: Colors.white,
                                ),
                          label: Text(
                            _saving
                                ? 'Posting...'
                                : (_type == ReportType.lost
                                    ? 'Post Lost Report'
                                    : 'Post Found Report'),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _type == ReportType.lost
                                  ? Colors.white
                                  : const Color(0xFF0B2545),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _dropdownDecoration(IconData icon) {
    final accent = _type == ReportType.lost
        ? const Color(0xFF0096FF)
        : const Color(0xFFEAB308);
    final tint = _type == ReportType.lost
        ? const Color(0xFFEFF6FF)
        : const Color(0xFFFFFBEB);
    return InputDecoration(
      prefixIcon: Icon(icon, color: accent),
      filled: true,
      fillColor: tint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.25))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.25))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent, width: 1.5)),
    );
  }

  Widget _sectionTitle(
    String text, {
    bool required = false,
  }) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        children: [
          TextSpan(text: text),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: Colors.redAccent,
              ),
            ),
        ],
      ),
    );
  }

  Widget _minimalField({
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    int? maxLength,
    int maxLines = 1,
    String? helperText,
    TextInputAction? textInputAction,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      textInputAction: textInputAction,
      validator: validator,
      style: const TextStyle(
        color: AppColors.ink,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 16,
        ),
        prefixIcon: icon == null
            ? null
            : Icon(
                icon,
                color: AppColors.ink,
                size: 24,
              ),
        helperText: helperText,
        helperStyle: const TextStyle(
          color: AppColors.slate,
          fontSize: 12,
        ),
        counterStyle: const TextStyle(
          color: AppColors.slate,
          fontSize: 12,
        ),
        border: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.border,
            width: 1.2,
          ),
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.border,
            width: 1.2,
          ),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.navy,
            width: 1.8,
          ),
        ),
        errorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: Colors.redAccent,
          ),
        ),
        focusedErrorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: Colors.redAccent,
            width: 1.8,
          ),
        ),
        contentPadding: EdgeInsets.only(
          left: icon == null ? 0 : 4,
          top: 12,
          bottom: 10,
        ),
      ),
    );
  }

  Widget _timeCard() {
    return InkWell(
      onTap: _pickTime,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.border,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.teal.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.schedule_rounded,
                color: AppColors.navy,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fmtDateTime(_time),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  const Text(
                    'Tap to change',
                    style: TextStyle(
                      color: AppColors.slate,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.slate,
              size: 30,
            ),
          ],
        ),
      ),
    );
  }
}
