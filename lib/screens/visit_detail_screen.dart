import 'package:flutter/material.dart';

import '../models/site_visit.dart';
import '../repositories/auth_repository.dart';
import '../repositories/visit_repository.dart';
import 'visit_form_screen.dart';
import '../models/visit_issue.dart';
import '../repositories/issue_repository.dart';
import 'report_issue_screen.dart';

class VisitDetailScreen extends StatefulWidget {
  final int visitId;
  const VisitDetailScreen({super.key, required this.visitId});

  @override
  State<VisitDetailScreen> createState() => _VisitDetailScreenState();
}

class _VisitDetailScreenState extends State<VisitDetailScreen> {
  final _visitRepo = VisitRepository();
  final _authRepo = AuthRepository();
  final _issueRepo = IssueRepository();
  final _commentCtrl = TextEditingController();

  bool _isLoading = true;
  String? _error;
  SiteVisit? _visit;
  bool _isSupervisor = false;
  bool _reviewing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final visit = await _visitRepo.fetchVisit(widget.visitId);
      final profile = await _authRepo.fetchMyProfile();
      if (!mounted) return;
      setState(() {
        _visit = visit;
        _isSupervisor = profile.isSupervisor;
        // _commentCtrl.text = visit.reviewComment ?? '';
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

  Future<void> _review(String status) async {
    if (status == 'changes_requested' && _commentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a comment for the engineer')),
      );
      return;
    }
    setState(() => _reviewing = true);
    try {
      await _visitRepo.reviewVisit(
        visitId: widget.visitId,
        status: status,
        comment: _commentCtrl.text.trim().isEmpty
            ? null
            : _commentCtrl.text.trim(),
      );
      await _load();
      _commentCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save review: $e')));
    } finally {
      if (mounted) setState(() => _reviewing = false);
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VisitFormScreen(visit: _visit)),
    );
    if (saved == true) _load();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete visit?'),
        content: const Text('This also deletes its issues. Cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _visitRepo.deleteVisit(widget.visitId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not delete: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = _visit;
    final isOwner = v != null && v.engineerId == _visitRepo.currentUserId;
    final canEdit = v != null && isOwner && v.approvalStatus != 'approved';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Visit Details'),
        actions: [
          if (canEdit)
            IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Edit',
                onPressed: _edit),
          if (_isSupervisor && v != null)
            IconButton(
                icon: const Icon(Icons.delete),
                tooltip: 'Delete',
                onPressed: _delete),
        ],
      ),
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
    final v = _visit!;
    final date = v.visitDate.toIso8601String().split('T').first;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _row('Site', v.siteName ?? '-', textTheme),
        _row('Engineer', v.engineerName ?? '-', textTheme),
        _row('Visit date', date, textTheme),
        _row('Weather', v.weather ?? '-', textTheme),
        _row('Summary', v.summary ?? '-', textTheme),
        _row('Review status', _statusLabel(v.approvalStatus), textTheme),
        if (v.reviewComment != null && v.reviewComment!.isNotEmpty)
          _row('Supervisor comment', v.reviewComment!, textTheme),
        if (_isSupervisor) ...[
          const Divider(height: 32),
          Text('Supervisor Review', style: textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _commentCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Comment',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _reviewing ? null : () => _review('approved'),
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _reviewing ? null : () => _review('changes_requested'),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Request Changes'),
                ),
              ),
            ],
          ),
        ],
        const Divider(height: 32),
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text('Issues', style: textTheme.titleMedium),
    TextButton.icon(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReportIssueScreen(visitId: widget.visitId),
        ),
      ),
      icon: const Icon(Icons.add),
      label: const Text('Report Issue'),
    ),
  ],
),
StreamBuilder<List<VisitIssue>>(
  stream: _issueRepo.streamIssues(widget.visitId),
  builder: (context, snap) {
    if (snap.hasError) {
      return Text('Could not load issues: ${snap.error}',
          style: TextStyle(color: scheme.error));
    }
    if (!snap.hasData) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final issues = snap.data!;
    if (issues.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No issues reported.'),
      );
    }
    return Column(
      children: [
        for (final i in issues)
          _IssueTile(
                  issue: i,
                  repo: _issueRepo,
                  isSupervisor: _isSupervisor,
          ),
      ],
    );
  },
),
      ],
    );
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'approved':
        return 'Approved';
      case 'changes_requested':
        return 'Changes Requested';
      default:
        return 'Pending';
    }
  }

  Widget _row(String label, String value, TextTheme t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.labelMedium),
          const SizedBox(height: 4),
          Text(value, style: t.titleMedium),
        ],
      ),
    );
  }
}

class _IssueTile extends StatelessWidget {
  final VisitIssue issue;
  final IssueRepository repo;
  final bool isSupervisor;
  const _IssueTile({
    required this.issue,
    required this.repo,
    required this.isSupervisor,
  });

  @override
  Widget build(BuildContext context) {
    final canUpdate = isSupervisor || issue.reportedBy == repo.currentUserId;
     return SizedBox(
      width: double.infinity,
      child: Card( 
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(issue.title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text('Severity: ${issue.severity}'),
            if (issue.photoUrl != null)
              FutureBuilder<String>(
                future: repo.signedUrl(issue.photoUrl!),
                builder: (context, snap) {
                  if (!snap.hasData) return const SizedBox(height: 8);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Image.network(snap.data!, height: 150, width: double.infinity, fit: BoxFit.cover)
                  );
                },
              ),
            if (canUpdate)
              DropdownButton<String>(
                value: issue.status,
                items: const [
                  DropdownMenuItem(value: 'open', child: Text('Open')),
                  DropdownMenuItem(
                      value: 'in_progress', child: Text('In progress')),
                  DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                ],
                onChanged: (v) {
                  if (v != null) repo.updateStatus(issue.id!, v);
                },
              )
            else
              Text('Status: ${issue.status}'),
          ],
        ),
      ),
    )
     );
  }
}