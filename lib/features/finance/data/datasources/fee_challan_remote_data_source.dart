/// Concrete Supabase data source for `fee_challans`. A thin subclass of the
/// generic [BaseRemoteDataSource] — RLS scopes every row by school, so no
/// manual tenant filter is added here.
library;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/data/base_remote_data_source.dart';
import '../dtos/fee_challan_dto.dart';

class FeeChallanRemoteDataSource extends BaseRemoteDataSource<FeeChallanDto> {
  FeeChallanRemoteDataSource(super.client)
      : super(table: Tables.feeChallans, fromJson: FeeChallanDto.fromJson);
}
