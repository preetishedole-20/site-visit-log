import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/visit_issue.dart';

class IssueRepository {
  final SupabaseClient _client = Supabase.instance.client;

  String? get currentUserId => _client.auth.currentUser?.id;

  // Realtime: issues badalte hi UI apne aap update
  Stream<List<VisitIssue>> streamIssues(int visitId) {
    return _client
        .from('visit_issues')
        .stream(primaryKey: ['id'])
        .eq('visit_id', visitId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((r) => VisitIssue.fromMap(r)).toList());
  }

  // Photo upload, path return karta hai (private bucket)
  Future<String> uploadPhoto(File file, int visitId) async {
    final ext = file.path.split('.').last;
    final path =
        '$visitId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from('visit_photos').upload(path, file);
    return path;
  }

  // Private bucket: dikhane ke liye signed URL
  Future<String> signedUrl(String path) {
    return _client.storage.from('visit_photos').createSignedUrl(path, 3600);
  }

  Future<void> addIssue(VisitIssue issue) async {
    await _client.from('visit_issues').insert(issue.toMap());
  }

  Future<void> updateStatus(int issueId, String status) async {
    await _client
        .from('visit_issues')
        .update({'status': status}).eq('id', issueId);
  }
}