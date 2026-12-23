class VisitIssue {
  final int? id;
  final int visitId;
  final String? reportedBy;
  final String title;
  final String severity;
  final String status;
  final String? photoUrl;

  VisitIssue({
    this.id,
    required this.visitId,
    this.reportedBy,
    required this.title,
    required this.severity,
    this.status = 'open',
    this.photoUrl,
  });

  factory VisitIssue.fromMap(Map<String, dynamic> map) {
    return VisitIssue(
      id: map['id'] as int,
      visitId: map['visit_id'] as int,
      reportedBy: map['reported_by'] as String?,
      title: map['title'] as String,
      severity: map['severity'] as String,
      status: map['status'] as String,
      photoUrl: map['photo_url'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'visit_id': visitId,
        'title': title,
        'severity': severity,
        'photo_url': photoUrl,
      };
}