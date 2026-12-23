import 'package:flutter/material.dart';

import '../models/site.dart';
import '../repositories/site_repository.dart';

class SitesScreen extends StatefulWidget {
  final bool isSupervisor;
  const SitesScreen({super.key, required this.isSupervisor});

  @override
  State<SitesScreen> createState() => _SitesScreenState();
}

class _SitesScreenState extends State<SitesScreen> {
  final _repo = SiteRepository();

  bool _isLoading = true;
  String? _error;
  List<Site> _sites = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final sites = await _repo.fetchSitesWithCounts();
      if (!mounted) return;
      setState(() {
        _sites = sites;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openForm([Site? site]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _SiteFormDialog(site: site),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sites'),
        backgroundColor: scheme.inversePrimary,
      ),
      floatingActionButton: widget.isSupervisor
          ? FloatingActionButton(
              onPressed: () => _openForm(),
              child: const Icon(Icons.add),
            )
          : null,
      body: _buildBody(scheme),
    );
  }

  Widget _buildBody(ColorScheme scheme) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Something went wrong:\n$_error',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.error)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_sites.isEmpty) {
      return Center(
        child: Text(widget.isSupervisor
            ? 'No sites yet. Tap + to add one.'
            : 'No sites yet.'),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        itemCount: _sites.length,
        itemBuilder: (context, i) {
          final s = _sites[i];
          return ListTile(
            title: Text(s.name),
            subtitle: Text(
              '${s.location ?? 'No location'}  •  ${s.status}\n'
              '${s.visitCount} visits  •  ${s.openIssueCount} open issues',
            ),
            isThreeLine: true,
            trailing: widget.isSupervisor
                ? IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Edit',
                    onPressed: () => _openForm(s),
                  )
                : null,
          );
        },
      ),
    );
  }
}

class _SiteFormDialog extends StatefulWidget {
  final Site? site;
  const _SiteFormDialog({this.site});

  @override
  State<_SiteFormDialog> createState() => _SiteFormDialogState();
}

class _SiteFormDialogState extends State<_SiteFormDialog> {
  final _repo = SiteRepository();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _locCtrl;
  late String _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.site?.name ?? '');
    _locCtrl = TextEditingController(text: widget.site?.location ?? '');
    _status = widget.site?.status ?? 'active';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final site = Site(
        id: widget.site?.id,
        name: _nameCtrl.text.trim(),
        location: _locCtrl.text.trim().isEmpty ? null : _locCtrl.text.trim(),
        status: _status,
      );
      if (widget.site == null) {
        await _repo.addSite(site);
      } else {
        await _repo.updateSite(site);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.site == null ? 'Add Site' : 'Edit Site'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Site name'),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Site name is required'
                  : null,
            ),
            TextFormField(
              controller: _locCtrl,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status'),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active')),
                DropdownMenuItem(value: 'completed', child: Text('Completed')),
              ],
              onChanged: (v) => setState(() => _status = v!),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}