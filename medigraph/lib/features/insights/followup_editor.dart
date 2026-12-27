import 'package:flutter/material.dart';

import '../../core/formatting.dart';
import '../../data/workspace.dart';

/// Edits a session-only follow-up. The caller handles saving after approval.
class FollowUpEditor extends StatefulWidget {
  const FollowUpEditor({super.key, this.reminder});
  final Reminder? reminder;

  @override
  State<FollowUpEditor> createState() => _FollowUpEditorState();
}

class _FollowUpEditorState extends State<FollowUpEditor> {
  late final _title = TextEditingController(text: widget.reminder?.title ?? '');
  late final _notes = TextEditingController(
    text: widget.reminder?.description ?? '',
  );
  late DateTime _date = widget.reminder?.date ?? DateTime.now();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.reminder == null ? 'Add follow-up' : 'Edit follow-up'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Follow-up name'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
            ),
            TextField(
              controller: _notes,
              decoration: const InputDecoration(labelText: 'Notes'),
              maxLines: 2,
            ),
            TextButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(displayDate(_date)),
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate:
                      _date.isBefore(DateTime(1900)) ||
                          _date.isAfter(DateTime(2100))
                      ? DateTime.now()
                      : _date,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2100),
                );
                if (mounted && date != null) setState(() => _date = date);
              },
            ),
            const Text('Changes are kept for this session.'),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, (
              _title.text.trim(),
              _date,
              _notes.text.trim(),
            ));
          }
        },
        child: const Text('Save'),
      ),
    ],
  );
}
