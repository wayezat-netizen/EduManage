import 'package:freezed_annotation/freezed_annotation.dart';

part 'section.freezed.dart';
part 'section.g.dart';

@freezed
class Section with _$Section {
  const Section._();

  const factory Section({
    required String id,
    required String name,
    String? description,
    @Default('active') String status,
    @Default(0) int students,
    @Default(0) int classes,
  }) = _Section;

  bool get isLocked => status == 'locked';

  factory Section.fromJson(Map<String, dynamic> json) => Section(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        status: json['status'] as String? ?? 'active',
      );
}