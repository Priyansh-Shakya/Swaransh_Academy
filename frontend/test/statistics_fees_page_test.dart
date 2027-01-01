import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_api_service.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_file_exporter.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_fees_page.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_report_state.dart';

void main() {
  testWidgets('CSV export downloads and offers to show the file', (
    tester,
  ) async {
    final exporter = _FakeStatisticsFileExporter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedReportMonthProvider.overrideWith((ref) => DateTime(2026, 12)),
          statisticsApiServiceProvider.overrideWithValue(_FeesApiService()),
          statisticsFileExporterProvider.overrideWithValue(exporter),
        ],
        child: const MaterialApp(home: StatisticsFeesPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Export fee report as CSV'));
    await tester.pumpAndSettle();

    expect(exporter.savedName, 'fees_report_2026-12');
    expect(exporter.savedCsv, contains('"student_id","status","scholar_no"'));
    expect(exporter.savedCsv, contains('Asha'));
    expect(find.text('CSV report downloaded.'), findsOneWidget);
    expect(find.byType(SnackBarAction), findsOneWidget);

    await tester.tap(find.text('Show file'));
    await tester.pumpAndSettle();
    expect(exporter.openedLocations, ['/mock/fees_report_2026-12.csv']);
  });

  testWidgets('fee table shows unpaid first and sorts by selected priority', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedReportMonthProvider.overrideWith((ref) => DateTime(2026, 12)),
          statisticsApiServiceProvider.overrideWithValue(_FeesApiService()),
        ],
        child: const MaterialApp(home: StatisticsFeesPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(DataTable),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.headingRowColor?.resolve({}), AppColors.goldLight);
    expect(table.headingTextStyle?.color, AppColors.textOnGold);
    expect(table.headingTextStyle?.fontSize, 15);
    expect(table.headingTextStyle?.fontWeight, FontWeight.w500);
    expect(table.dataRowMinHeight, 80);
    expect(table.dataRowMaxHeight, 120);
    expect(
      tester
          .widget<SizedBox>(
            find.byKey(const ValueKey('fee-table-filter-spacing')),
          )
          .height,
      AppSpacing.md,
    );
    expect(table.columns.first.label, isA<Text>());
    expect((table.columns.first.label as Text).data, 'Status');
    expect(table.rows.first.key, const ValueKey<int>(101));
    expect(table.rows.last.key, const ValueKey<int>(104));
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Not billed'), findsOneWidget);
    expect((table.columns[5].label as Text).data, 'This month due');
    expect((table.columns[6].label as Text).data, 'Previous due');
    final filterDecorator = tester.widget<InputDecorator>(
      find
          .descendant(
            of: find.byKey(const ValueKey('fee-status-priority')),
            matching: find.byType(InputDecorator),
          )
          .first,
    );
    expect(filterDecorator.decoration.fillColor, AppColors.surface);
    expect(filterDecorator.decoration.border, isA<OutlineInputBorder>());

    await tester.ensureVisible(
      find.byKey(const ValueKey('fee-status-priority')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fee-status-priority')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paid first').last);
    await tester.pumpAndSettle();

    final sortedTable = tester.widget<DataTable>(find.byType(DataTable));
    expect(sortedTable.rows.first.key, const ValueKey<int>(102));
    expect(sortedTable.rows.last.key, const ValueKey<int>(104));
    expect(find.text('Monthly equivalent from quarterly plan'), findsOneWidget);
    expect(find.text('View breakdown'), findsOneWidget);
  });

  testWidgets('a month before billing start does not list student rows', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedReportMonthProvider.overrideWith((ref) => DateTime(2026, 12)),
          statisticsApiServiceProvider.overrideWithValue(
            _FeesApiService(billingNotTracked: true),
          ),
        ],
        child: const MaterialApp(home: StatisticsFeesPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Billing not tracked for this month.'), findsOneWidget);
    expect(find.byType(DataTable), findsNothing);
  });
}

class _FakeStatisticsFileExporter extends StatisticsFileExporter {
  String? savedName;
  String? savedCsv;
  final openedLocations = <String>[];

  @override
  Future<String?> saveCsv({
    required String name,
    required Uint8List bytes,
  }) async {
    savedName = name;
    savedCsv = utf8.decode(bytes);
    return '/mock/$name.csv';
  }

  @override
  Future<ExportedFileOpenResult> showFile(String savedLocation) async {
    openedLocations.add(savedLocation);
    return ExportedFileOpenResult.opened;
  }
}

class _FeesApiService extends StatisticsApiService {
  _FeesApiService({this.billingNotTracked = false}) : super(Dio());

  final bool billingNotTracked;

  @override
  Future<FeesReport> getFeesReport(String month) async => FeesReport(
    month: month,
    billingStartDate: DateTime(2027, 1, 1),
    billingNotTracked: billingNotTracked,
    amountCollected: 3000,
    amountPending: billingNotTracked ? 0 : 4200,
    paidStudentsCount: billingNotTracked ? 0 : 1,
    unpaidStudentsCount: billingNotTracked ? 0 : 1,
    upcomingStudentsCount: billingNotTracked ? 0 : 1,
    notBilledStudentsCount: billingNotTracked ? 0 : 1,
    yearToDateRevenue: 17000,
    paymentModes: const [],
    recentPayments: const [],
    overdueStudents: const [],
    students: billingNotTracked
        ? const []
        : [
            FeeStudentReportItem(
              studentId: 102,
              scholarNo: '102',
              name: 'Ravi',
              subjects: ['Tabla'],
              contact: '9876543210',
              monthlyFee: 1200,
              monthlyFeeNote: null,
              amountDue: 0,
              thisMonthDue: 0,
              previousDue: 0,
              previousDueByMonth: [],
              paidTill: DateTime(2027, 3, 31),
              dueDate: DateTime(2027, 12, 31),
              status: 'paid',
              overdueCycles: 0,
            ),
            FeeStudentReportItem(
              studentId: 101,
              scholarNo: null,
              name: 'Asha',
              subjects: ['Sitar', 'Vocal'],
              contact: '9876543210',
              monthlyFee: 2500,
              monthlyFeeNote: 'Monthly equivalent from quarterly plan',
              amountDue: 3000,
              thisMonthDue: 2500,
              previousDue: 500,
              previousDueByMonth: [FeeMonthDue(month: '2026-11', amount: 500)],
              paidTill: DateTime(2026, 11, 30),
              dueDate: DateTime(2026, 12, 1),
              status: 'unpaid',
              overdueCycles: 1,
            ),
            FeeStudentReportItem(
              studentId: 103,
              scholarNo: '103',
              name: 'Nisha',
              subjects: ['Tabla'],
              contact: null,
              monthlyFee: 1200,
              monthlyFeeNote: null,
              amountDue: 1200,
              thisMonthDue: 1200,
              previousDue: 0,
              previousDueByMonth: [],
              paidTill: null,
              dueDate: DateTime(2026, 12, 20),
              status: 'upcoming',
              overdueCycles: 0,
            ),
            FeeStudentReportItem(
              studentId: 104,
              scholarNo: '104',
              name: 'Zara',
              subjects: ['Tabla'],
              contact: null,
              monthlyFee: 1200,
              monthlyFeeNote: null,
              amountDue: 0,
              thisMonthDue: 0,
              previousDue: 0,
              previousDueByMonth: [],
              paidTill: null,
              dueDate: null,
              status: 'not_billed',
              overdueCycles: 0,
            ),
          ],
  );
}
