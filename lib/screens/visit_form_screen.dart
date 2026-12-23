import 'package:flutter/material.dart';

import '../models/site.dart';
import '../models/site_visit.dart';
import '../repositories/site_repository.dart';
import '../repositories/visit_repository.dart';

class VisitFormScreen extends StatefulWidget {
  final SiteVisit? visit; // null = Add, non-null = Edit
  const VisitFormScreen({super.key, this.visit});

  @override
  State<VisitFormScreen> createState() => _VisitFormScreenState();
}

class _VisitFormScreenState extends State<VisitFormScreen> {
  final _visitRepo = VisitRepository();
  final _siteRepo = SiteRepository();
  final _formKey = GlobalKey<FormState>();
  final _summaryCtrl = TextEditingController();

  List<Site> _sites = [];
  bool _loadingSites = true;
  String? _loadError;
  bool _saving = false;

  int? _siteId;
  DateTime _date = DateTime.now();
  String? _weather;

  static const _weatherOptions = ['Sunny', 'Cloudy', 'Rainy', 'Windy'];

  bool get _isEdit => widget.visit != null;
  bool get _locked => widget.visit?.approvalStatus == 'approved';

  @override
  void initState() {
    super.initState();
    final v = widget.visit;
    if (v != null) {
      _siteId = v.siteId;
      _date = v.visitDate;
      _weather = v.weather;
      _summaryCtrl.text = v.summary ?? '';
    }
    _loadSites();
  }

  @override
  void dispose() {
    _summaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSites() async {
    setState(() {
      _loadingSites = true;
      _loadError = null;
    });
    try {
      final sites = await _siteRepo.fetchSites();
      if (!mounted) return;
      setState(() {
        _sites = sites;
        _loadingSites = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loadingSites = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final visit = SiteVisit(
        id: widget.visit?.id,
        siteId: _siteId!,
        visitDate: _date,
        weather: _weather,
        summary: _summaryCtrl.text.trim().isEmpty
            ? null
            : _summaryCtrl.text.trim(),
      );
      if (_isEdit) {
        await _visitRepo.updateVisit(visit);
      } else {
        await _visitRepo.addVisit(visit);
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
    final scheme = Theme.of(context).colorScheme;
    final dateText = _date.toIso8601String().split('T').first;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Visit' : 'Log Visit')),
      body: _buildBody(scheme, dateText),
    );
  }

  Widget _buildBody(ColorScheme scheme, String dateText) {
    if (_loadingSites) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load sites:\n$_loadError',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.error)),
              const SizedBox(height: 16),
              ElevatedButton(
                  onPressed: _loadSites, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_locked) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'This visit has been approved by a supervisor and can no longer be edited.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<int>(
            initialValue: _siteId,
            decoration: const InputDecoration(
              labelText: 'Site',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final s in _sites)
                DropdownMenuItem(value: s.id, child: Text(s.name)),
            ],
            onChanged: (v) => setState(() => _siteId = v),
            validator: (v) => v == null ? 'Please select a site' : null,
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Visit date',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(dateText),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _weather,
            decoration: const InputDecoration(
              labelText: 'Weather',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final w in _weatherOptions)
                DropdownMenuItem(value: w, child: Text(w)),
            ],
            onChanged: (v) => setState(() => _weather = v),
            validator: (v) => v == null ? 'Please select weather' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _summaryCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Summary',
              border: OutlineInputBorder(),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Summary is required'
                : null,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}