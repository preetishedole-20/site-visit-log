class SiteVisit {
  final int? id;
  final int siteId;
  final String? engineerId;
  final DateTime visitDate;
  final String? weather;
  final String? summary;
  final String approvalStatus;
  final String? reviewedBy;
  final String? reviewComment;

  // Join se aane wale display fields
  final String? siteName;
  final String? engineerName;

  SiteVisit({
    this.id,
    required this.siteId,
    this.engineerId,
    required this.visitDate,
    this.weather,
    this.summary,
    this.approvalStatus = 'pending',
    this.reviewedBy,
    this.reviewComment,
    this.siteName,
    this.engineerName,
  });

  factory SiteVisit.fromMap(Map<String, dynamic> map) {
    final site = map['sites'] as Map<String, dynamic>?;
    final engineer = map['engineer'] as Map<String, dynamic>?;
    return SiteVisit(
      id: map['id'] as int,
      siteId: map['site_id'] as int,
      engineerId: map['engineer_id'] as String?,
      visitDate: DateTime.parse(map['visit_date'] as String),
      weather: map['weather'] as String?,
      summary: map['summary'] as String?,
      approvalStatus: map['approval_status'] as String,
      reviewedBy: map['reviewed_by'] as String?,
      reviewComment: map['review_comment'] as String?,
      siteName: site?['name'] as String?,
      engineerName: engineer?['full_name'] as String?,
    );
  }

  // engineer_id aur approval_status DB sambhalta hai
  Map<String, dynamic> toMap() => {
        'site_id': siteId,
        'visit_date': visitDate.toIso8601String().split('T').first,
        'weather': weather,
        'summary': summary,
      };
}