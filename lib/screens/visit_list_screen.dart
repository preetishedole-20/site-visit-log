import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_visit_screen.dart';

import '../models/site_visit.dart';
import 'visit_detail_screen.dart';

class VisitListScreen extends StatefulWidget {
  const VisitListScreen({super.key});

  @override
  State<VisitListScreen> createState() => _VisitListScreenState();
}

class _VisitListScreenState extends State<VisitListScreen> {
  final _client = Supabase.instance.client;

  bool _isLoading = true;
  String? _error;
  List<SiteVisit> _visits = [];

  @override
  void initState() {
    super.initState();
    _loadVisits();
  }

  Future<void> _loadVisits() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await _client
          .from('site_visits')
          .select()
          .order('visit_date', ascending: false);
      setState(() {
        _visits = data.map((row) => SiteVisit.fromMap(row)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
       _error = 'Could not load visits. Check your internet and try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Site Visit Log'),
        backgroundColor: scheme.inversePrimary,
      ),
      body: _buildBody(scheme),
      floatingActionButton: FloatingActionButton(
  onPressed: () async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddVisitScreen()),
    );
    if (added == true) _loadVisits();
  },
  child: const Icon(Icons.add),
),
    );
  }

  Widget _buildBody(ColorScheme scheme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Something went wrong:\n$_error',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadVisits,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_visits.isEmpty) {
      return const Center(child: Text('No visits yet. Tap + to add one.'));
    }

    return RefreshIndicator(
      onRefresh: _loadVisits,
      child: ListView.builder(
        itemCount: _visits.length,
        itemBuilder: (context, index) {
          final visit = _visits[index];
          return ListTile(
            title: Text(visit.siteName),
            subtitle: Text(
              '${visit.engineerName}  •  '
              '${visit.visitDate.toIso8601String().split('T').first}',
            ),
            onTap: () async {
             await Navigator.push(
             context,
             MaterialPageRoute(builder: (_) => VisitDetailScreen(visit: visit)),
            );
            _loadVisits();
           },
          );
        },
      ),
    );
  }
}