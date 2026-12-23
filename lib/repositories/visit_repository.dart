import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/site_visit.dart';

class VisitRepository {
  final SupabaseClient _client = Supabase.instance.client;

  String? get currentUserId => _client.auth.currentUser?.id;

  // Join: sites(name) aur profiles(full_name) as engineer
  static const _select =
      '*, sites(name), engineer:profiles!site_visits_engineer_id_fkey(full_name)';

     Future<void> addVisit(SiteVisit visit) async {
    await _client.from('site_visits').insert(visit.toMap());
  }

  Future<void> updateVisit(SiteVisit visit) async {
    await _client
        .from('site_visits')
        .update(visit.toMap())
        .eq('id', visit.id!);
  }
  
    Future<SiteVisit> fetchVisit(int id) async {
    final row = await _client
        .from('site_visits')
        .select(_select)
        .eq('id', id)
        .single();
    return SiteVisit.fromMap(row);
  }

  // Only for supervissors (RLS + trigger dono enforce karte hain)
  Future<void> reviewVisit({
    required int visitId,
    required String status, // 'approved' ya 'changes_requested'
    String? comment,
  }) async {
    await _client.from('site_visits').update({
      'approval_status': status,
      'reviewed_by': currentUserId,
      'review_comment': comment,
    }).eq('id', visitId);
  }

  Future<void> deleteVisit(int id) async {
    await _client.from('site_visits').delete().eq('id', id);
  }


  Future<List<SiteVisit>> fetchVisits({
    String? search,
    String? approvalStatus,
    int? siteId,
    bool myVisitsOnly = false,
  }) async {
    var query = _client.from('site_visits').select(_select);

    if (approvalStatus != null) {
      query = query.eq('approval_status', approvalStatus);
    }
    if (siteId != null) {
      query = query.eq('site_id', siteId);
    }
    if (myVisitsOnly && currentUserId != null) {
      query = query.eq('engineer_id', currentUserId!);
    }

    final data = await query.order('visit_date', ascending: false);
    var visits = data.map((row) => SiteVisit.fromMap(row)).toList();

    // Search: site name ya summary (client side filter, joined column par)
    
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      visits = visits
          .where((v) =>
              (v.siteName ?? '').toLowerCase().contains(q) ||
              (v.summary ?? '').toLowerCase().contains(q))
          .toList();
    }
    return visits;
  }
}