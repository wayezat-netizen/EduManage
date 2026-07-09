/// Concrete Supabase data source for `attendance`. A thin subclass of the
/// generic [BaseRemoteDataSource] — RLS scopes rows to the school and (for
/// teachers) their assigned classes, so no manual filter is added here.
library;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/data/base_remote_data_source.dart';
import '../dtos/attendance_dto.dart';

class AttendanceRemoteDataSource extends BaseRemoteDataSource<AttendanceDto> {
  AttendanceRemoteDataSource(super.client)
      : super(table: Tables.attendance, fromJson: AttendanceDto.fromJson);
}
