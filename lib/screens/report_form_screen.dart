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
import '../services/tts_service.dart';
import '../services/urp_service.dart';
import '../theme.dart';
import '../utils.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _note = TextEditingController();
  final _private = TextEditingController();

  String _type = ReportType.lost;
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
    setState(() { _labeling = true; _toolMsg = null; });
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
        if (isFinal) _listening = false;
      });
    });
    if (!mounted) return;
    setState(() {
      _listening = ok;
      if (!ok) _toolMsg = 'Microphone or speech service is not available (check the permission).';
    });
  }

  Future<void> _getGps() async {
    setState(() { _locating = true; _toolMsg = null; });
    final p = await LocationService.instance.current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (p == null) {
        _toolMsg = 'GPS unavailable. Turn on location and allow the permission.';
      } else {
        _lat = p.latitude;
        _lng = p.longitude;
        _toolMsg = 'GPS attached (accuracy about ${p.accuracy.round()} m).';
      }
    });
  }

  Widget _aiTools() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionTitle('Photo, voice and GPS'),
      const SizedBox(height: 6),
      const Text('Optional. They earn extra URP points and improve matching.',
          style: TextStyle(color: AppColors.slate, fontSize: 15)),
      const SizedBox(height: 14),
      Wrap(spacing: 10, runSpacing: 10, children: [
        OutlinedButton.icon(
          onPressed: _labeling ? null : () => _takePhoto(ImageSource.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Take photo'),
        ),
        OutlinedButton.icon(
          onPressed: _labeling ? null : () => _takePhoto(ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Gallery'),
        ),
        OutlinedButton.icon(
          onPressed: _toggleMic,
          icon: Icon(_listening ? Icons.mic : Icons.mic_none),
          label: Text(_listening ? 'Listening... tap to stop' : 'Speak description'),
        ),
        OutlinedButton.icon(
          onPressed: _locating ? null : _getGps,
          icon: Icon(_lat != null ? Icons.location_on : Icons.my_location),
          label: Text(_lat != null ? 'GPS attached' : (_locating ? 'Locating...' : 'Use my GPS')),
        ),
      ]),
      if (_labeling)
        const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
      if (_photoBytes != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(_photoBytes!, height: 160, fit: BoxFit.cover),
          ),
        ),
      if (_labels.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 6, children: [for (final l in _labels) Chip(label: Text(l))]),
        ),
      if (_toolMsg != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_toolMsg!, style: const TextStyle(color: AppColors.slate, fontSize: 13)),
        ),
    ]);
  }

  @override
  void dispose() {
    SttService.instance.stop();
    _title.dispose();
    _desc.dispose();
    _note.dispose();
    _private.dispose();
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
      _chipError =
          _category == null || _location == null;
    });

    if (!ok || _chipError) return;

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
        await UrpService.award(u.uid, verdict.delta, 'Spam blocked: ${verdict.reasons.first}');
        if (mounted) {
          setState(() => _error =
              'Local SI blocked this report (${verdict.reasons.join(', ')}). '
              '${verdict.delta} URP. Please fix it and try again.');
        }
        return;
      }

      final res = await repo.createReport(
        draft,
        privateDetail: _private.text,
      );

      await UrpService.award(u.uid, verdict.delta, verdict.reasons.join(', '));
      if (res.matches.isNotEmpty) {
        await UrpService.award(
            u.uid, LocalSi.pointsPerMatchFound, '${res.matches.length} possible match(es) found');
        await TtsService.instance.speak(LocalSi.speakMatch(res.matches.first));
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
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            size: 30,
          ),
          color: AppColors.navy,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Report an item',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              32,
              24,
              32,
              32,
            ),
            children: [
              _typeSelector(),

              const SizedBox(height: 32),

              _sectionTitle(
                'Category',
                required: true,
              ),

              const SizedBox(height: 16),

              Wrap(
                spacing: 10,
                runSpacing: 12,
                children: [
                  for (final c in kCategories)
                    _pill(
                      label: c,
                      selected: _category == c,
                      onTap: () {
                        setState(() {
                          _category = c;
                          _chipError = false;
                        });
                      },
                    ),
                ],
              ),

              const SizedBox(height: 34),

              _sectionTitle('Item details'),

              const SizedBox(height: 14),

              _minimalField(
                controller: _title,
                hint: 'Item title',
                icon: Icons.edit_outlined,
                maxLength: 80,
                textInputAction:
                TextInputAction.next,
                validator: (v) {
                  if (v == null ||
                      v.trim().length < 3) {
                    return 'At least 3 characters';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 24),

              _minimalField(
                controller: _desc,
                hint: 'Public description',
                maxLength: 500,
                maxLines: 4,
                helperText:
                'Do not include serial numbers or ID numbers.',
              ),

              const SizedBox(height: 34),

              _aiTools(),

              const SizedBox(height: 34),

              _sectionTitle(
                'Where?',
                required: true,
              ),

              const SizedBox(height: 16),

              Wrap(
                spacing: 10,
                runSpacing: 12,
                children: [
                  for (final l in kLocations)
                    _pill(
                      label: l,
                      selected: _location == l,
                      onTap: () {
                        setState(() {
                          _location = l;
                          _chipError = false;
                        });
                      },
                    ),
                ],
              ),

              if (_chipError)
                Padding(
                  padding: const EdgeInsets.only(
                    top: 10,
                  ),
                  child: Text(
                    'Please choose a category and a location.',
                    style: TextStyle(
                      color: cs.error,
                      fontSize: 13,
                    ),
                  ),
                ),

              const SizedBox(height: 34),

              _sectionTitle(
                _type == ReportType.lost
                    ? 'When did you lose it?'
                    : 'When did you find it?',
              ),

              const SizedBox(height: 14),

              _timeCard(),

              const SizedBox(height: 34),

              _sectionTitle('Handover'),

              const SizedBox(height: 14),

              _minimalField(
                controller: _note,
                hint: 'Handover note',
                maxLength: 200,
                maxLines: 3,
                helperText:
                'Suggest a safe, public place.',
              ),

              const SizedBox(height: 34),

              _sectionTitle(
                'Private verification',
              ),

              const SizedBox(height: 4),

              const Text(
                'Only you can see this detail.',
                style: TextStyle(
                  color: AppColors.slate,
                  fontSize: 15,
                ),
              ),

              const SizedBox(height: 14),

              _minimalField(
                controller: _private,
                hint: 'Verification detail',
                icon: Icons.lock_outline,
                maxLength: 300,
                maxLines: 3,
                helperText:
                'Use something only the real owner would know.',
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
                  onPressed:
                  _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                    AppColors.navy,
                    disabledBackgroundColor:
                    AppColors.navy.withValues(
                      alpha: 0.5,
                    ),
                    shape:
                    RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(18),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                    width: 19,
                    height: 19,
                    child:
                    CircularProgressIndicator(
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
                        : 'Post report',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight:
                      FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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

  Widget _typeSelector() {
    final lost = _type == ReportType.lost;

    return Container(
      height: 88,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
        BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.border,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _typeButton(
              selected: lost,
              icon: Icons.search_rounded,
              label: 'I lost something',
              onTap: () {
                setState(() {
                  _type = ReportType.lost;
                });
              },
            ),
          ),
          Expanded(
            child: _typeButton(
              selected: !lost,
              icon:
              Icons.inventory_2_outlined,
              label: 'I found something',
              onTap: () {
                setState(() {
                  _type =
                      ReportType.found;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeButton({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration:
        const Duration(milliseconds: 160),
        height: double.infinity,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.navy
              : Colors.white,
          borderRadius:
          BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 23,
              color: selected
                  ? Colors.white
                  : AppColors.navy,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                textAlign:
                TextAlign.center,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : AppColors.navy,
                  fontSize: 15,
                  fontWeight: selected
                      ? FontWeight.w700
                      : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration:
        const Duration(milliseconds: 140),
        padding:
        const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.navy
              : Colors.white,
          borderRadius:
          BorderRadius.circular(22),
          border: Border.all(
            color: selected
                ? AppColors.navy
                : AppColors.border,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : AppColors.navy,
            fontSize: 14,
            fontWeight: selected
                ? FontWeight.w700
                : FontWeight.w600,
          ),
        ),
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
        border:
        const UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.border,
            width: 1.2,
          ),
        ),
        enabledBorder:
        const UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.border,
            width: 1.2,
          ),
        ),
        focusedBorder:
        const UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.navy,
            width: 1.8,
          ),
        ),
        errorBorder:
        const UnderlineInputBorder(
          borderSide: BorderSide(
            color: Colors.redAccent,
          ),
        ),
        focusedErrorBorder:
        const UnderlineInputBorder(
          borderSide: BorderSide(
            color: Colors.redAccent,
            width: 1.8,
          ),
        ),
        contentPadding:
        EdgeInsets.only(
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
      borderRadius:
      BorderRadius.circular(20),
      child: Container(
        padding:
        const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
          BorderRadius.circular(20),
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
              decoration:
              BoxDecoration(
                color: AppColors.teal
                    .withValues(alpha: 0.10),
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
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    fmtDateTime(_time),
                    style:
                    const TextStyle(
                      color: AppColors.ink,
                      fontSize: 16,
                      fontWeight:
                      FontWeight.w600,
                    ),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  const Text(
                    'Tap to change',
                    style:
                    TextStyle(
                      color:
                      AppColors.slate,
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