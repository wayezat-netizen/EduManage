/// Concrete Supabase data sources for `staff` and its assignment junction.
/// Thin subclasses of the generic [BaseRemoteDataSource] — RLS scopes rows to
/// the school and admin-only writes, so no manual filter is added here.
library;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/data/base_remote_data_source.dart';
import '../dtos/staff_dto.dart';
import '../dtos/teacher_assignment_dto.dart';

class StaffRemoteDataSource extends BaseRemoteDataSource<StaffDto> {
  StaffRemoteDataSource(super.client)
      : super(table: Tables.staff, fromJson: StaffDto.fromJson);
}

class TeacherAssignmentRemoteDataSource
    extends BaseRemoteDataSource<TeacherAssignmentDto> {
  TeacherAssignmentRemoteDataSource(super.client)
      : super(
          table: Tables.teacherAssignments,
          fromJson: TeacherAssignmentDto.fromJson,
        );
}
