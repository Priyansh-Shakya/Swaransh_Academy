import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_api_service.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_providers.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_formatters.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_report_sections.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_report_state.dart';

class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

enum _ReportSection { courses, posts, admissions }

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  final Set<_ReportSection> _expandedReports = {};

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedReportMonthProvider);
    final monthQuery = _monthQueryValue(month);
    final feesOverview = ref.watch(feesOverviewProvider(monthQuery));

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Statistics'),
        centerTitle: true,
        backgroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Refresh open reports',
            onPressed: _expandedReports.isEmpty
                ? null
                : () => _refreshExpandedReports(monthQuery),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _BillingStartTile(month: monthQuery),
                const SizedBox(height: AppSpacing.md),
                _MonthPicker(
                  month: month,
                  onMonthSelected: (selected) =>
                      ref.read(selectedReportMonthProvider.notifier).state =
                          selected,
                ),
                const SizedBox(height: AppSpacing.lg),
                _ReportExpansionTile(
                  title: 'Courses',
                  subtitle: 'New courses added this month',
                  icon: Icons.menu_book_outlined,
                  expanded: _expandedReports.contains(_ReportSection.courses),
                  onExpansionChanged: (expanded) =>
                      _setReportExpanded(_ReportSection.courses, expanded),
                  onBuildReport: (context, ref) {
                    final reportProvider = coursesReportProvider(monthQuery);
                    return reportAsyncContent(
                      report: ref.watch(reportProvider),
                      onRetry: () => ref.invalidate(reportProvider),
                      builder: (report) => CoursesReportDetails(report: report),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _ReportExpansionTile(
                  title: 'Posts',
                  subtitle: 'Posts created this month',
                  icon: Icons.dynamic_feed_outlined,
                  expanded: _expandedReports.contains(_ReportSection.posts),
                  onExpansionChanged: (expanded) =>
                      _setReportExpanded(_ReportSection.posts, expanded),
                  onBuildReport: (context, ref) {
                    final reportProvider = postsReportProvider(monthQuery);
                    return reportAsyncContent(
                      report: ref.watch(reportProvider),
                      onRetry: () => ref.invalidate(reportProvider),
                      builder: (report) => PostsReportDetails(report: report),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _ReportExpansionTile(
                  title: 'Admissions',
                  subtitle: 'New admissions this month',
                  icon: Icons.assignment_outlined,
                  expanded: _expandedReports.contains(
                    _ReportSection.admissions,
                  ),
                  onExpansionChanged: (expanded) =>
                      _setReportExpanded(_ReportSection.admissions, expanded),
                  onBuildReport: (context, ref) {
                    final reportProvider = admissionsReportProvider(monthQuery);
                    return reportAsyncContent(
                      report: ref.watch(reportProvider),
                      onRetry: () => ref.invalidate(reportProvider),
                      builder: (report) =>
                          AdmissionsReportDetails(report: report),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push('/statistics/fees'),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: AppColors.navy,
                        ),
                        title: Text('Fees'),
                        subtitle: feesOverview.when(
                          loading: () => const Text('Loading unpaid count...'),
                          error: (error, _) =>
                              Text('Could not load unpaid count: $error'),
                          data: (report) => Text(
                            report.billingNotTracked
                                ? 'Billing not tracked this month'
                                : '${report.unpaidStudentsCount} unpaid · '
                                      '${formatRupees(report.previousDueAmount)} previous due',
                          ),
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _setReportExpanded(_ReportSection section, bool expanded) {
    setState(() {
      if (expanded) {
        _expandedReports.add(section);
      } else {
        _expandedReports.remove(section);
      }
    });
  }

  void _refreshExpandedReports(String month) {
    if (_expandedReports.contains(_ReportSection.courses)) {
      ref.invalidate(coursesReportProvider(month));
    }
    if (_expandedReports.contains(_ReportSection.posts)) {
      ref.invalidate(postsReportProvider(month));
    }
    if (_expandedReports.contains(_ReportSection.admissions)) {
      ref.invalidate(admissionsReportProvider(month));
    }
  }
}

class _BillingStartTile extends ConsumerWidget {
  const _BillingStartTile({required this.month});

  final String month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billingStartDate = ref.watch(billingStartDateProvider);
    return Material(
      color: AppColors.goldLight.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('billing-start-date-picker'),
        borderRadius: BorderRadius.circular(14),
        onTap: billingStartDate.hasValue
            ? () => _editDate(context, ref, billingStartDate.value!.date)
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.gold, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    color: AppColors.navy,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Billing cycle start',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  const SizedBox(width: 32),
                  Expanded(
                    child: billingStartDate.when(
                      loading: () => const Text('Loading…'),
                      error: (error, _) => Text(
                        'Could not load: $error',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      data: (setting) => Text(
                        MaterialLocalizations.of(
                          context,
                        ).formatMediumDate(setting.date),
                        style: AppTypography.bodyLarge.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: AppColors.navy),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editDate(
    BuildContext context,
    WidgetRef ref,
    DateTime initialDate,
  ) async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selectedDate == null || !context.mounted) return;

    try {
      final preview = await ref
          .read(statisticsApiServiceProvider)
          .previewBillingStartDate(date: selectedDate, month: month);
      if (!context.mounted) return;
      final amount = preview.amountDelta.abs().toStringAsFixed(2);
      final effect = preview.amountDelta >= 0
          ? 'hide ₹$amount in dues'
          : 'add ₹$amount in dues';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Preview billing cycle change'),
          content: Text(
            'For $month, this will $effect for '
            '${preview.affectedStudentsCount} students. '
            'Existing joining dates and payment records will not be changed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save date'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;

      await ref
          .read(statisticsApiServiceProvider)
          .setBillingStartDate(selectedDate);
      ref.invalidate(billingStartDateProvider);
      ref.invalidate(feesOverviewProvider);
      ref.invalidate(feesReportProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Billing cycle start date updated.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update billing date: $error')),
        );
      }
    }
  }
}

class _MonthPicker extends StatelessWidget {
  const _MonthPicker({required this.month, required this.onMonthSelected});

  final DateTime month;
  final ValueChanged<DateTime> onMonthSelected;

  @override
  Widget build(BuildContext context) {
    final label = MaterialLocalizations.of(context).formatMonthYear(month);
    return Material(
      color: AppColors.goldLight.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('report-month-picker'),
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final selected = await showDialog<DateTime>(
            context: context,
            builder: (_) => _MonthSelectionDialog(initialMonth: month),
          );
          if (selected != null) onMonthSelected(selected);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.gold, width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_month_outlined, color: AppColors.navy),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Report Month',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.arrow_drop_down, color: AppColors.navy),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthSelectionDialog extends StatefulWidget {
  const _MonthSelectionDialog({required this.initialMonth});

  final DateTime initialMonth;

  @override
  State<_MonthSelectionDialog> createState() => _MonthSelectionDialogState();
}

class _MonthSelectionDialogState extends State<_MonthSelectionDialog> {
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  late int _year = widget.initialMonth.year;
  late int _month = widget.initialMonth.month;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Previous year',
            onPressed: _year <= 2000 ? null : () => setState(() => _year--),
            icon: const Icon(Icons.chevron_left),
          ),
          Text('$_year', style: AppTypography.titleLarge),
          IconButton(
            tooltip: 'Next year',
            onPressed: _year >= 2100 ? null : () => setState(() => _year++),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width > 450
            ? 360
            : MediaQuery.sizeOf(context).width * 0.8,
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisExtent: 52,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
          ),
          itemCount: _monthNames.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            final month = index + 1;
            final isSelected = _month == month;
            return Material(
              color: isSelected ? AppColors.success : AppColors.ivoryDeep,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _month = month),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppColors.success : AppColors.divider,
                    ),
                  ),
                  child: Text(
                    _monthNames[index],
                    style: AppTypography.bodySmall.copyWith(
                      color: isSelected ? Colors.white : AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, DateTime(_year, _month)),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
          ),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

String _monthQueryValue(DateTime month) =>
    '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';

class _ReportExpansionTile extends StatelessWidget {
  const _ReportExpansionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.expanded,
    required this.onExpansionChanged,
    required this.onBuildReport,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool expanded;
  final ValueChanged<bool> onExpansionChanged;
  final Widget Function(BuildContext context, WidgetRef ref) onBuildReport;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppColors.divider),
    );
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: expanded,
        onExpansionChanged: onExpansionChanged,
        backgroundColor: AppColors.surface,
        collapsedBackgroundColor: AppColors.surface,
        shape: shape,
        collapsedShape: shape,
        tilePadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        childrenPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.navy),
        title: Text(
          title,
          style: AppTypography.bodyLarge.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(subtitle),
        children: [
          Consumer(builder: (context, ref, _) => onBuildReport(context, ref)),
        ],
      ),
    );
  }
}
