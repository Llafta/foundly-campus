import 'package:flutter/material.dart';

import '../config.dart';
import '../models/report.dart';
import '../services/repository.dart';

/// Safe handover request, used by the report card AND the detail screen.
/// Name + email go ONLY to the report owner, and only because the user presses Send.
Future<void> requestHandover(BuildContext context, Report report) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _HandoverDialog(report: report),
  );
}

class _HandoverDialog extends StatefulWidget {
  final Report report;

  const _HandoverDialog({required this.report});

  @override
  State<_HandoverDialog> createState() => _HandoverDialogState();
}

class _HandoverDialogState extends State<_HandoverDialog> {
  final _controller = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;

    if (_controller.text.trim().length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write a short message (at least 5 characters).'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await repo.sendHandoverRequest(widget.report, _controller.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request sent to the owner.')),
      );
      Navigator.of(context).pop();
    } on RepoException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return AlertDialog(
      title: Text(report.isLost ? 'I may have found this' : 'I think this is mine'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Your name and email are shared ONLY with the report owner, so they can '
              'verify you and arrange a handover in a public place.'),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLength: 300,
            maxLines: 3,
            enabled: !_submitting,
            decoration: const InputDecoration(
              labelText: 'Message',
              helperText: 'Describe something only the owner would know: marks, contents, wallpaper, a name inside.',
              helperMaxLines: 3,
              border: OutlineInputBorder(),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Send request'),
        ),
      ],
    );
  }
}
