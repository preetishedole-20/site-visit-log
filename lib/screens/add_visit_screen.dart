import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/site_visit.dart';

class AddVisitScreen extends StatefulWidget {
  final SiteVisit? visit;

  const AddVisitScreen({super.key, this.visit});

  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _siteController = TextEditingController();
  final _engineerController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _visitDate = DateTime.now();
  bool _isSaving = false;

  @override
void initState() {
  super.initState();
  final v = widget.visit;
  if (v != null) {
    _siteController.text = v.siteName;
    _engineerController.text = v.engineerName;
    _notesController.text = v.notes ?? '';
    _visitDate = v.visitDate;
  }
}
  @override
  void dispose() {
    _siteController.dispose();
    _engineerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _visitDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final visit = SiteVisit(
        siteName: _siteController.text.trim(),
        engineerName: _engineerController.text.trim(),
        visitDate: _visitDate,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      final table = Supabase.instance.client.from('site_visits');
       if (widget.visit == null) {
       await table.insert(visit.toMap());
        } else {
        await table.update(visit.toMap()).eq('id', widget.visit!.id!);
       }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _visitDate.toIso8601String().split('T').first;

    return Scaffold(
      appBar: AppBar(
      title: Text(widget.visit == null ? 'Add Visit' : 'Edit Visit'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _siteController,
              decoration: const InputDecoration(
                labelText: 'Site name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Site name is required'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _engineerController,
              decoration: const InputDecoration(
                labelText: 'Engineer name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Engineer name is required'
                  : null,
            ),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                side: BorderSide(color: Theme.of(context).colorScheme.outline),
                borderRadius: BorderRadius.circular(4),
              ),
              title: Text('Visit date: $dateText'),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}