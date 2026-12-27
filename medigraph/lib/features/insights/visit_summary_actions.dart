import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatting.dart';
import '../../data/models.dart';
import '../../widgets/controls.dart';
import '../../widgets/screen.dart';

/// Keeps user-edited questions in the current visit view.
class VisitSummaryActions extends StatefulWidget {
  const VisitSummaryActions({
    super.key,
    required this.summary,
    required this.facts,
    required this.questions,
  });
  final String summary;
  final List<MedicalFact> facts;
  final List<String> questions;

  @override
  State<VisitSummaryActions> createState() => _VisitSummaryActionsState();
}

class _VisitSummaryActionsState extends State<VisitSummaryActions> {
  late final _questions = List<String>.of(widget.questions);

  Future<void> _edit([int? index]) async {
    var value = index == null ? '' : _questions[index];
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(index == null ? 'Add question' : 'Edit question'),
        content: TextFormField(
          initialValue: value,
          onChanged: (text) => value = text,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Question'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, value.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted || result == null || result.isEmpty) return;
    setState(() {
      if (index == null) {
        _questions.add(result);
      } else {
        _questions[index] = result;
      }
    });
  }

  Future<void> _copy() async {
    final text = [
      'Visit summary',
      widget.summary,
      '',
      'Records to bring',
      for (final f in widget.facts)
        '${f.name}: ${f.value} ${f.unit} · ${displayDate(f.date)} · Page ${f.page}',
      '',
      'Questions for your doctor',
      for (final q in _questions) '• $q',
    ].join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Visit summary copied.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not copy the summary.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Questions for your doctor'),
            for (var i = 0; i < _questions.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_questions[i]),
                trailing: Wrap(
                  children: [
                    IconButton(
                      tooltip: 'Edit question',
                      onPressed: () => _edit(i),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Remove question',
                      onPressed: () => setState(() => _questions.removeAt(i)),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            TextButton.icon(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Add question'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      OutlineButton(label: 'Copy visit summary', onPressed: _copy),
    ],
  );
}
