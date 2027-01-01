import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_api_service.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';

final coursesReportProvider = FutureProvider.family<CoursesReport, String>(
  (ref, month) =>
      ref.watch(statisticsApiServiceProvider).getCoursesReport(month),
);

final postsReportProvider = FutureProvider.family<PostsReport, String>(
  (ref, month) => ref.watch(statisticsApiServiceProvider).getPostsReport(month),
);

final admissionsReportProvider =
    FutureProvider.family<AdmissionsReport, String>(
      (ref, month) =>
          ref.watch(statisticsApiServiceProvider).getAdmissionsReport(month),
    );

final feesOverviewProvider = FutureProvider.family<FeesOverview, String>(
  (ref, month) =>
      ref.watch(statisticsApiServiceProvider).getFeesOverview(month),
);

final feesReportProvider = FutureProvider.family<FeesReport, String>(
  (ref, month) => ref.watch(statisticsApiServiceProvider).getFeesReport(month),
);

final billingStartDateProvider = FutureProvider<BillingStartDate>(
  (ref) => ref.watch(statisticsApiServiceProvider).getBillingStartDate(),
);
