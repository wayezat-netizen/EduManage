class Section {
  const Section({
    required this.id, required this.name, this.description, this.vicePrincipalId,
    this.vicePrincipalName, this.groupType, this.status = 'active', this.students = 0,
    this.classes = 0, required this.createdAt,
  });

  final String id;
  final String name;
  final String? description;
  final String? vicePrincipalId;
  final String? vicePrincipalName;
  final String? groupType;
  final String status;
  final int students;
  final int classes;
  final DateTime createdAt;
  bool get isLocked => status == 'locked';

  Section copyWith({String? name, String? description, String? vicePrincipalId,
      String? vicePrincipalName, String? groupType, String? status, int? students,
      int? classes, DateTime? createdAt}) => Section(
    id: id, name: name ?? this.name, description: description ?? this.description,
    vicePrincipalId: vicePrincipalId ?? this.vicePrincipalId,
    vicePrincipalName: vicePrincipalName ?? this.vicePrincipalName,
    groupType: groupType ?? this.groupType, status: status ?? this.status,
    students: students ?? this.students, classes: classes ?? this.classes,
    createdAt: createdAt ?? this.createdAt,
  );

  factory Section.fromJson(Map<String, dynamic> json) => Section(
    id: json['id'] as String, name: json['name'] as String,
    description: json['description'] as String?, status: json['status'] as String? ?? 'active',
    vicePrincipalId: json['vice_principal_id'] as String?,
    vicePrincipalName: json['vice_principal_name'] as String?, groupType: json['group_type'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );
}
