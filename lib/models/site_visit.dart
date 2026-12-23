class SiteVisit {
  final int? id;
  final String siteName;
  final String engineerName;
  final DateTime visitDate;
  final String? notes;

  SiteVisit({
    this.id,
    required this.siteName,
    required this.engineerName,
    required this.visitDate,
    this.notes,
  });

  // Came From Supabase Map -> SiteVisit object 
  factory SiteVisit.fromMap(Map<String, dynamic> map) {
    return SiteVisit(
      id: map['id'] as int,
      siteName: map['site_name'] as String,
      engineerName: map['engineer_name'] as String,
      visitDate: DateTime.parse(map['visit_date'] as String),
      notes: map['notes'] as String?,
    );
  }

  // SiteVisit object -> going to Supabase Map 
  Map<String, dynamic> toMap() {
    return {
      'site_name': siteName,
      'engineer_name': engineerName,
      'visit_date': visitDate.toIso8601String().split('T').first,
      'notes': notes,
    };
  }
}