import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/site.dart';

class SiteRepository {
  final SupabaseClient _client = Supabase.instance.client;

  // Dropdown ke liye simple list
  Future<List<Site>> fetchSites() async {
    final data = await _client.from('sites').select().order('name');
    return data.map((row) => Site.fromMap(row)).toList();
  }

  // Sites screen ke liye: visit count + open issue count
  Future<List<Site>> fetchSitesWithCounts() async {
    final data = await _client
        .from('sites')
        .select('*, site_visits(id, visit_issues(status))')
        .order('name');

    return data.map((row) {
      final visits = (row['site_visits'] as List?) ?? [];
      var openIssues = 0;
      for (final v in visits) {
        final issues = (v['visit_issues'] as List?) ?? [];
        openIssues += issues.where((i) => i['status'] != 'resolved').length;
      }
      return Site.fromMap({
        ...row,
        'visit_count': visits.length,
        'open_issue_count': openIssues,
      });
    }).toList();
  }

  Future<void> addSite(Site site) async {
    await _client.from('sites').insert(site.toMap());
  }

  Future<void> updateSite(Site site) async {
    await _client.from('sites').update(site.toMap()).eq('id', site.id!);
  }
}