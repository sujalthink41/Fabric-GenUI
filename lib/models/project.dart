class ProjectDetail {
  ProjectDetail({
    required this.id,
    required this.name,
    required this.description,
    required this.isActive,
    required this.teamMembers,
  });

  final String id;
  final String name;
  final String description;
  final bool isActive;
  final List<String> teamMembers;

  factory ProjectDetail.fromJson(Map<String, dynamic> json) {
    return ProjectDetail(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Untitled',
      description: json['description'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? false,
      teamMembers: (json['team_members'] as List?)?.cast<String>() ?? const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'is_active': isActive,
        'team_members': teamMembers,
      };
}

