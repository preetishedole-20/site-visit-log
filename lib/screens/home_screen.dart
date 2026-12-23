import 'package:flutter/material.dart';

import '../models/site.dart';
import '../models/site_visit.dart';
import '../repositories/auth_repository.dart';
import '../repositories/site_repository.dart';
import '../repositories/visit_repository.dart';
import 'sites_screen.dart';
import 'visit_form_screen.dart';
import 'visit_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _visitRepo = VisitRepository();
  final _siteRepo = SiteRepository();
  final _authRepo = AuthRepository();
  final _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String? _error;
  List<SiteVisit> _visits = [];
  List<Site> _sites = [];

  String? _statusFilter;
  int? _siteFilter;
  bool _myVisitsOnly = false;
  bool _isSupervisor = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadSites();
    _load();
  }

  Future<void> _loadProfile() async {
  try {
    final p = await _authRepo.fetchMyProfile();
    if (mounted) setState(() => _isSupervisor = p.isSupervisor);
  } catch (_) {}
}

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSites() async {
    try {
      final sites = await _siteRepo.fetchSites();
      if (mounted) setState(() => _sites = sites);
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final visits = await _visitRepo.fetchVisits(
        search: _searchCtrl.text,
        approvalStatus: _statusFilter,
        siteId: _siteFilter,
        myVisitsOnly: _myVisitsOnly,
      );
      if (!mounted) return;
      setState(() {
        _visits = visits;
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Site Visits'),
        backgroundColor: scheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.apartment),
            tooltip: 'Sites',
            onPressed: () => Navigator.push(
            context,
           MaterialPageRoute(
           builder: (_) => SitesScreen(isSupervisor: _isSupervisor),
              ),
          ),
         ),

          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _authRepo.signOut,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
          onPressed: () async {
          final added = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => const VisitFormScreen()),
        );
        if (added == true) _load();
       },
           child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'Search by site or summary',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          _buildFilters(),
          Expanded(child: _buildBody(scheme)),
        ],
      ),
    );
  }

Widget _buildFilters() {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Wrap(
      spacing: 8,
      runSpacing: 0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilterChip(
          label: const Text('My Visits'),
          selected: _myVisitsOnly,
          onSelected: (v) {
            setState(() => _myVisitsOnly = v);
            _load();
          },
        ),
        for (final s in const [
          ['pending', 'Pending'],
          ['approved', 'Approved'],
          ['changes_requested', 'Changes Requested'],
        ])
          ChoiceChip(
            label: Text(s[1]),
            selected: _statusFilter == s[0],
            onSelected: (v) {
              setState(() => _statusFilter = v ? s[0] : null);
              _load();
            },
          ),
        DropdownButton<int?>(
          value: _siteFilter,
          hint: const Text('All sites'),
          items: [
            const DropdownMenuItem<int?>(
                value: null, child: Text('All sites')),
            for (final s in _sites)
              DropdownMenuItem<int?>(value: s.id, child: Text(s.name)),
          ],
          onChanged: (v) {
            setState(() => _siteFilter = v);
            _load();
          },
        ),
      ],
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
              ElevatedButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_visits.isEmpty) {
      return const Center(child: Text('No visits found.'));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        itemCount: _visits.length,
        itemBuilder: (context, i) {
          final v = _visits[i];
          final date = v.visitDate.toIso8601String().split('T').first;
          return ListTile(
            title: Text(v.siteName ?? 'Unknown site'),
            subtitle: Text('${v.engineerName ?? 'Unknown'}  •  $date'),
            trailing: _StatusBadge(status: v.approvalStatus),
            onTap: () async {
               await Navigator.push(
                context,
               MaterialPageRoute(
                builder: (_) => VisitDetailScreen(visitId: v.id!),
              ),
              );
              _load();
        },
          );
        },
      ),
    );
  }
}

// Icon + text (sirf colour nahi), colours Theme se
class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    late final IconData icon;
    late final String label;
    late final Color bg;
    late final Color fg;
    switch (status) {
      case 'approved':
        icon = Icons.check_circle;
        label = 'Approved';
        bg = scheme.primaryContainer;
        fg = scheme.onPrimaryContainer;
        break;
      case 'changes_requested':
        icon = Icons.edit_note;
        label = 'Changes Requested';
        bg = scheme.errorContainer;
        fg = scheme.onErrorContainer;
        break;
      default:
        icon = Icons.hourglass_top;
        label = 'Pending';
        bg = scheme.secondaryContainer;
        fg = scheme.onSecondaryContainer;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: fg)),
        ],
      ),
    );
  }
}