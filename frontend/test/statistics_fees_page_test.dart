import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_api_service.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_fees_page.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_report_state.dart';

void main() {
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
    expect(table.rows.last.key, const ValueKey<int>(102));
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

    await tester.tap(find.byKey(const ValueKey('fee-status-priority')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paid first').last);
    await tester.pumpAndSettle();

    final sortedTable = tester.widget<DataTable>(find.byType(DataTable));
    expect(sortedTable.rows.first.key, const ValueKey<int>(102));
    expect(sortedTable.rows.last.key, const ValueKey<int>(101));
    expect(find.text('Monthly equivalent from quarterly plan'), findsOneWidget);
    expect(find.text('This month due: ₹2,500'), findsOneWidget);
  });
}

class _FeesApiService extends StatisticsApiService {
  _FeesApiService() : super(Dio());

  @override
  Future<FeesReport> getFeesReport(String month) async => FeesReport(
    month: month,
    amountCollected: 3000,
    amountPending: 2500,
    paidStudentsCount: 1,
    unpaidStudentsCount: 1,
    yearToDateRevenue: 17000,
    paymentModes: const [],
    recentPayments: const [],
    overdueStudents: const [],
    students: [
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
        arrears: 0,
        arrearsByMonth: [],
        paidTill: DateTime(2027, 3, 31),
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
        amountDue: 2500,
        thisMonthDue: 2500,
        arrears: 0,
        arrearsByMonth: [],
        paidTill: DateTime(2026, 11, 30),
        status: 'unpaid',
        overdueCycles: 1,
      ),
    ],
  );
}
