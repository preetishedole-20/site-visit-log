import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/site_visit.dart';
import 'add_visit_screen.dart';

class VisitDetailScreen extends StatefulWidget {
  final SiteVisit visit;

  const VisitDetailScreen({super.key, required this.visit});

  @override
  State<VisitDetailScreen> createState() => _VisitDetailScreenState();
}

class _VisitDetailScreenState extends State<VisitDetailScreen> {
  late SiteVisit _visit;

  @override
  void initState() {
    super.initState();
    _visit = widget.visit;
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddVisitScreen(visit: _visit)),
    );
    if (saved != true) return;

    try {
      final row = await Supabase.instance.client
          .from('site_visits')
          .select()
          .eq('id', _visit.id!)
          .single();
      if (!mounted) return;
      setState(() => _visit = SiteVisit.fromMap(row));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh: $e')),
      );
    }
  }

  Future<void> _delete() async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete visit?'),
      content: const Text('This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Delete',
            style: TextStyle(color: Theme.of(ctx).colorScheme.error),
          ),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  try {
    await Supabase.instance.client
        .from('site_visits')
        .delete()
        .eq('id', _visit.id!);
    if (!mounted) return;
    Navigator.pop(context);
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not delete: $e')),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dateText = _visit.visitDate.toIso8601String().split('T').first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Visit Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit',
            onPressed: _edit,
          ),
          IconButton(
           icon: const Icon(Icons.delete),
           tooltip: 'Delete',
           onPressed: _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DetailRow(label: 'Site name', value: _visit.siteName, style: textTheme),
          _DetailRow(label: 'Engineer', value: _visit.engineerName, style: textTheme),
          _DetailRow(label: 'Visit date', value: dateText, style: textTheme),
          _DetailRow(
            label: 'Notes',
            value: (_visit.notes == null || _visit.notes!.isEmpty)
                ? 'No notes'
                : _visit.notes!,
            style: textTheme,
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final TextTheme style;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: style.labelMedium),
          const SizedBox(height: 4),
          Text(value, style: style.titleMedium),
        ],
      ),
    );
  }
}