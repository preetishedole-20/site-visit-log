class Site {
  final int? id;
  final String name;
  final String? location;
  final String status;
  final int visitCount;
  final int openIssueCount;

  Site({
    this.id,
    required this.name,
    this.location,
    this.status = 'active',
    this.visitCount = 0,
    this.openIssueCount = 0,
  });

  factory Site.fromMap(Map<String, dynamic> map) {
    return Site(
      id: map['id'] as int,
      name: map['name'] as String,
      location: map['location'] as String?,
      status: map['status'] as String,
      visitCount: (map['visit_count'] as int?) ?? 0,
      openIssueCount: (map['open_issue_count'] as int?) ?? 0,
    );
  }

  // created_by DB khud auth.uid() se bhar deta hai
  Map<String, dynamic> toMap() => {
        'name': name,
        'location': location,
        'status': status,
      };
}