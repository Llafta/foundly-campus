import 'package:flutter/material.dart';

import '../models/report.dart';
import '../config.dart';
import '../services/repository.dart';

const handoverPoints = <String, String>{
  'security': 'Campus security desk',
  'library': 'Library service desk',
  'reception': 'Administration reception',
};

Future<void> showOwnershipClaimForm(BuildContext context, Report report) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ClaimSheet(report: report),
  );
}

class _ClaimSheet extends StatefulWidget {
  final Report report;
  const _ClaimSheet({required this.report});
  @override
  State<_ClaimSheet> createState() => _ClaimSheetState();
}

class _ClaimSheetState extends State<_ClaimSheet> {
  final answers = List.generate(3, (_) => TextEditingController());
  late Future<List<String>> questions;
  String point = handoverPoints.keys.first;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    questions = repo.getVerificationQuestions(widget.report.id);
  }

  @override
  void dispose() {
    for (final c in answers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (answers.any((c) => c.text.trim().isEmpty)) {
      setState(() => error = 'Answer all three questions.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await repo.submitClaim(
          widget.report, answers.map((c) => c.text).toList(), point);
      if (mounted) Navigator.pop(context);
    } on RepoException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
          child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: FutureBuilder<List<String>>(
          future: questions,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.data!.length != 3) {
              return const Text(
                  'The item holder has not set up ownership questions yet.');
            }
            return SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  Text('Verify ownership',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                      'Your answers are visible to the item holder only.'),
                  for (var i = 0; i < 3; i++) ...[
                    const SizedBox(height: 16),
                    Text(snapshot.data![i]),
                    TextField(
                        controller: answers[i],
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'Your answer')),
                  ],
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                      initialValue: point,
                      decoration: const InputDecoration(
                          labelText: 'Safe handover point'),
                      items: handoverPoints.entries
                          .map((e) => DropdownMenuItem(
                              value: e.key, child: Text(e.value)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => point = v);
                      }),
                  if (error != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error))),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: saving ? null : submit,
                      child: Text(saving ? 'Sending…' : 'Submit claim')),
                ]));
          },
        ),
      ));
}
