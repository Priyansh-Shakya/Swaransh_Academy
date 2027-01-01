import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_api_service.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_page.dart';

void main() {
  testWidgets('reports load on expansion and persist after scrolling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _FakeStatisticsApiService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [statisticsApiServiceProvider.overrideWithValue(api)],
        child: const MaterialApp(home: StatisticsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('Posts'), findsOneWidget);
    expect(find.text('Admissions'), findsOneWidget);
    expect(find.text('Fees'), findsOneWidget);
    expect(find.text('Report Month'), findsOneWidget);
    expect(find.text('Billing cycle start'), findsOneWidget);
    expect(find.textContaining('2027'), findsOneWidget);
    expect(find.byType(ExpansionTile), findsNWidgets(3));
    expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsOneWidget);
    expect(api.coursesMonths, isEmpty);
    expect(api.postsMonths, isEmpty);
    expect(api.admissionsMonths, isEmpty);
    expect(api.feesOverviewMonths, hasLength(1));
    await tester.tap(find.byKey(const ValueKey('report-month-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('January').last);
    await tester.pumpAndSettle();

    final januaryTile = find
        .ancestor(
          of: find.text('January').last,
          matching: find.byType(Material),
        )
        .first;
    expect(tester.widget<Material>(januaryTile).color, AppColors.success);
    expect(tester.getSize(januaryTile).height, greaterThanOrEqualTo(48));

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    final year = DateTime.now().year;
    await tester.tap(find.text('Posts'));
    await tester.pumpAndSettle();

    expect(api.postsMonths, ['${year.toString().padLeft(4, '0')}-01']);
    expect(api.coursesMonths, isEmpty);
    expect(api.admissionsMonths, isEmpty);
    expect(
      api.feesOverviewMonths.last,
      '${year.toString().padLeft(4, '0')}-01',
    );
    expect(find.text('January $year'), findsOneWidget);
    expect(find.text('Posts this month'), findsOneWidget);

    await tester.tap(find.byTooltip('Refresh open reports'));
    await tester.pumpAndSettle();
    expect(api.postsMonths, [
      '${year.toString().padLeft(4, '0')}-01',
      '${year.toString().padLeft(4, '0')}-01',
    ]);
    expect(api.coursesMonths, isEmpty);
    expect(api.admissionsMonths, isEmpty);

    await tester.ensureVisible(find.text('Courses').first);
    await tester.tap(find.text('Courses').first);
    await tester.pumpAndSettle();
    expect(api.coursesMonths, ['${year.toString().padLeft(4, '0')}-01']);
    expect(api.admissionsMonths, isEmpty);
    expect(find.text('Total active courses'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Admissions'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Admissions').first);
    await tester.pumpAndSettle();
    expect(api.admissionsMonths, ['${year.toString().padLeft(4, '0')}-01']);
    expect(find.text('Active students by subject'), findsOneWidget);

    await tester.tap(find.byTooltip('Refresh open reports'));
    await tester.pumpAndSettle();
    expect(api.coursesMonths, hasLength(2));
    expect(api.postsMonths, hasLength(3));
    expect(api.admissionsMonths, hasLength(2));

    await tester.scrollUntilVisible(
      find.text('Courses').first,
      -120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Total active courses'), findsOneWidget);
  });

  testWidgets('fees tile shows unpaid count and previous due amount', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _FakeStatisticsApiService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [statisticsApiServiceProvider.overrideWithValue(api)],
        child: const MaterialApp(home: StatisticsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Fees'),
      120,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('4 unpaid · ₹1,200 previous due'), findsOneWidget);
    expect(api.feesOverviewMonths, hasLength(1));
  });

  testWidgets('fees tile says when the report month is not tracked', (
    tester,
  ) async {
    final api = _FakeStatisticsApiService(billingNotTracked: true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [statisticsApiServiceProvider.overrideWithValue(api)],
        child: const MaterialApp(home: StatisticsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Fees'),
      120,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Billing not tracked this month'), findsOneWidget);
  });

  testWidgets('billing date is previewed before saving', (tester) async {
    final api = _FakeStatisticsApiService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [statisticsApiServiceProvider.overrideWithValue(api)],
        child: const MaterialApp(home: StatisticsPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('billing-start-date-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(api.previewedMonths, hasLength(1));
    expect(find.textContaining('hide ₹18000.00 in dues'), findsOneWidget);
    expect(find.textContaining('12 students'), findsOneWidget);
    expect(api.savedDates, isEmpty);

    await tester.tap(find.text('Save date'));
    await tester.pumpAndSettle();

    expect(api.savedDates, [DateTime(2027, 1, 1)]);
  });
}

class _FakeStatisticsApiService extends StatisticsApiService {
  _FakeStatisticsApiService({this.billingNotTracked = false}) : super(Dio());

  final bool billingNotTracked;
  final coursesMonths = <String>[];
  final postsMonths = <String>[];
  final admissionsMonths = <String>[];
  final feesOverviewMonths = <String>[];
  final previewedMonths = <String>[];
  final savedDates = <DateTime>[];

  @override
  Future<BillingStartDate> getBillingStartDate() async =>
      BillingStartDate(date: DateTime(2027, 1, 1));

  @override
  Future<BillingStartDatePreview> previewBillingStartDate({
    required DateTime date,
    required String month,
  }) async {
    previewedMonths.add(month);
    return BillingStartDatePreview(
      currentDate: DateTime(2027, 1, 1),
      proposedDate: date,
      month: month,
      affectedStudentsCount: 12,
      amountDelta: 18000,
    );
  }

  @override
  Future<BillingStartDate> setBillingStartDate(DateTime date) async {
    savedDates.add(date);
    return BillingStartDate(date: date);
  }

  @override
  Future<FeesOverview> getFeesOverview(String month) async {
    feesOverviewMonths.add(month);
    return FeesOverview(
      month: month,
      unpaidStudentsCount: 4,
      previousDueAmount: 1200,
      billingStartDate: DateTime(2027, 1, 1),
      billingNotTracked: billingNotTracked,
    );
  }

  @override
  Future<CoursesReport> getCoursesReport(String month) async {
    coursesMonths.add(month);
    return CoursesReport(
      month: month,
      totalActiveCourses: 6,
      newCoursesCount: 1,
      newCourses: [
        CourseReportItem(
          id: 1,
          courseName: 'Violin',
          createdAt: DateTime.utc(2026, 1, 10),
        ),
      ],
    );
  }

  @override
  Future<PostsReport> getPostsReport(String month) async {
    postsMonths.add(month);
    return PostsReport(
      month: month,
      postsCreatedCount: 2,
      likesCount: 5,
      postsByType: const [
        PostTypeCount(postType: 'text', count: 1),
        PostTypeCount(postType: 'photo', count: 1),
      ],
      latestPosts: const [],
    );
  }

  @override
  Future<AdmissionsReport> getAdmissionsReport(String month) async {
    admissionsMonths.add(month);
    return AdmissionsReport(
      month: month,
      newAdmissionsCount: 2,
      lastMonthNewAdmissionsCount: 1,
      totalActiveStudents: 8,
      studentsBySubject: const [
        SubjectStudentCount(subjectName: 'Violin', studentCount: 4),
      ],
      studentsByBatch: const [
        BatchStudentCount(batch: 'morning', studentCount: 5),
      ],
      newStudents: const [],
    );
  }
}
