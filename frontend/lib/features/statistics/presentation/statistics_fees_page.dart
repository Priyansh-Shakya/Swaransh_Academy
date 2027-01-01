import 'dart:convert';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/features/statistics/data/statistics_providers.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_report_sections.dart';
import 'package:swaransh_academy/features/statistics/presentation/statistics_report_state.dart';
import 'package:url_launcher/url_launcher.dart';

enum _FeeStatusPriority { unpaid, paid }

class StatisticsFeesPage extends ConsumerStatefulWidget {
  const StatisticsFeesPage({super.key});

  @override
  ConsumerState<StatisticsFeesPage> createState() => _StatisticsFeesPageState();
}

class _StatisticsFeesPageState extends ConsumerState<StatisticsFeesPage> {
  _FeeStatusPriority _statusPriority = _FeeStatusPriority.unpaid;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedReportMonthProvider);
    final monthKey = _monthQueryValue(month);
    final reportProvider = feesReportProvider(monthKey);
    final report = ref.watch(reportProvider);
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(month);

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Fees'),
        centerTitle: true,
        backgroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Refresh fee report',
            onPressed: () {
              ref.invalidate(reportProvider);
              ref.invalidate(feesOverviewProvider(monthKey));
            },
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Export fee report as CSV',
            onPressed: report.hasValue
                ? () => _exportCsv(
                    context,
                    report.value!,
                    _sortStudents(report.value!.students),
                  )
                : null,
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _ReportMonthHeader(monthLabel: monthLabel),
                const SizedBox(height: AppSpacing.lg),
                reportAsyncContent(
                  report: report,
                  onRetry: () => ref.invalidate(reportProvider),
                  builder: (data) => _buildReport(context, data, monthLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReport(
    BuildContext context,
    FeesReport report,
    String monthLabel,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _SummaryCard(
            label: 'Collected this month',
            amount: report.amountCollected,
            color: AppColors.success,
          ),
          _SummaryCard(
            label: 'Pending fees',
            amount: report.amountPending,
            color: report.amountPending > 0
                ? AppColors.error
                : AppColors.success,
          ),
          _SummaryCard(
            label: 'Year-to-date revenue',
            amount: report.yearToDateRevenue,
            color: AppColors.navy,
          ),
          _CountCard(
            label: 'Paid students',
            count: report.paidStudentsCount,
            color: AppColors.success,
          ),
          _CountCard(
            label: 'Unpaid students',
            count: report.unpaidStudentsCount,
            color: AppColors.error,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      _ReportSectionCard(
        title: 'Overdue students',
        subtitle: 'At least two scheduled fee payments are still unpaid.',
        child: report.overdueStudents.isEmpty
            ? const _EmptyMessage('No overdue students.')
            : Column(
                children: [
                  for (final student in report.overdueStudents)
                    ListTile(
                      key: ValueKey('overdue-${student.studentId}'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.error,
                      ),
                      title: Text(student.name),
                      subtitle: Text(
                        '${student.overdueCycles} unpaid billing cycles · '
                        'Total due ${_formatRupees(student.amountDue)}',
                      ),
                    ),
                ],
              ),
      ),
      const SizedBox(height: AppSpacing.md),
      _ReportSectionCard(
        title: 'Recent payments',
        subtitle: 'Payments recorded in $monthLabel.',
        child: report.recentPayments.isEmpty
            ? const _EmptyMessage('No payments recorded this month.')
            : Column(
                children: [
                  for (final payment in report.recentPayments)
                    ListTile(
                      key: ValueKey('payment-${payment.id}'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.receipt_long_outlined,
                        color: AppColors.navy,
                      ),
                      title: Text(payment.studentName),
                      subtitle: Text(
                        '${MaterialLocalizations.of(context).formatMediumDate(payment.paidOn)} · '
                        '${_modeLabel(payment.mode)}',
                      ),
                      trailing: Text(
                        _formatRupees(payment.amount),
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
      ),
      const SizedBox(
        key: ValueKey('fee-table-filter-spacing'),
        height: AppSpacing.md,
      ),
      _ReportSectionCard(
        title: 'Payments by mode',
        subtitle: 'Collected during $monthLabel.',
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final mode in report.paymentModes)
              _SummaryCard(
                label: _modeLabel(mode.mode),
                amount: mode.amount,
                color: AppColors.navy,
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      _buildStudentTable(context, report, monthLabel),
    ],
  );

  Widget _buildStudentTable(
    BuildContext context,
    FeesReport report,
    String monthLabel,
  ) {
    final students = _sortStudents(report.students);
    return _ReportSectionCard(
      title: 'Student fee status',
      subtitle: 'Monthly equivalent and unpaid amounts through $monthLabel.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 220,
              child: DropdownButtonFormField<_FeeStatusPriority>(
                key: const ValueKey('fee-status-priority'),
                initialValue: _statusPriority,
                isExpanded: true,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.normal,
                ),
                decoration: InputDecoration(
                  labelText: 'Sort by status',
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: AppColors.navy,
                      width: 1.5,
                    ),
                  ),
                ),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _statusPriority = value);
                  }
                },
                items: const [
                  DropdownMenuItem(
                    value: _FeeStatusPriority.unpaid,
                    child: Text('Unpaid first'),
                  ),
                  DropdownMenuItem(
                    value: _FeeStatusPriority.paid,
                    child: Text('Paid first'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (students.isEmpty)
            const _EmptyMessage('No active students with fees for this month.')
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: const WidgetStatePropertyAll(
                  AppColors.goldLight,
                ),
                headingTextStyle: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textOnGold,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                dataRowMinHeight: 80,
                dataRowMaxHeight: 120,
                columns: const [
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Scholar no.')),
                  DataColumn(label: Text('Name')),
                  DataColumn(label: Text('Subjects')),
                  DataColumn(label: Text('Monthly fee')),
                  DataColumn(label: Text('Amount due')),
                  DataColumn(label: Text('Paid till')),
                  DataColumn(label: Text('Contact')),
                  DataColumn(label: Text('Reminder')),
                ],
                rows: [
                  for (final student in students)
                    DataRow(
                      key: ValueKey<int>(student.studentId),
                      cells: [
                        DataCell(_StatusBadge(status: student.status)),
                        DataCell(
                          Text(
                            student.scholarNo?.trim().isNotEmpty == true
                                ? student.scholarNo!
                                : '—',
                          ),
                        ),
                        DataCell(Text(student.name)),
                        DataCell(Text(student.subjects.join(', '))),
                        DataCell(
                          _MoneyWithNote(
                            amount: student.monthlyFee,
                            note: student.monthlyFeeNote,
                          ),
                        ),
                        DataCell(
                          _AmountDueCell(
                            student: student,
                            reportMonth: report.month,
                          ),
                        ),
                        DataCell(
                          Text(
                            student.paidTill == null
                                ? '—'
                                : MaterialLocalizations.of(
                                    context,
                                  ).formatMediumDate(student.paidTill!),
                          ),
                        ),
                        DataCell(Text(student.contact ?? '—')),
                        DataCell(
                          IconButton(
                            tooltip: student.contact?.trim().isNotEmpty == true
                                ? 'Send fee reminder'
                                : 'No contact number',
                            onPressed:
                                student.status == 'unpaid' &&
                                    student.contact?.trim().isNotEmpty == true
                                ? () => _showReminderOptions(
                                    context,
                                    student,
                                    monthLabel,
                                  )
                                : null,
                            icon: const Icon(Icons.send_outlined),
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<FeeStudentReportItem> _sortStudents(
    List<FeeStudentReportItem> students,
  ) {
    final result = [...students];
    result.sort((first, second) {
      final firstPriority = first.status == _statusPriority.name ? 0 : 1;
      final secondPriority = second.status == _statusPriority.name ? 0 : 1;
      final statusOrder = firstPriority.compareTo(secondPriority);
      return statusOrder != 0
          ? statusOrder
          : first.name.toLowerCase().compareTo(second.name.toLowerCase());
    });
    return result;
  }

  Future<void> _exportCsv(
    BuildContext context,
    FeesReport report,
    List<FeeStudentReportItem> students,
  ) async {
    final headers = [
      'student_id',
      'status',
      'scholar_no',
      'name',
      'subjects',
      'monthly_fee',
      'monthly_fee_note',
      'this_month_due',
      'arrears',
      'older_months_due_breakdown',
      'amount_due',
      'paid_till',
      'contact',
      'unpaid_cycles',
    ];
    final rows = [
      headers,
      for (final student in students)
        [
          student.studentId.toString(),
          student.status,
          student.scholarNo ?? '',
          student.name,
          student.subjects.join('; '),
          student.monthlyFee.toStringAsFixed(2),
          student.monthlyFeeNote ?? '',
          student.thisMonthDue.toStringAsFixed(2),
          student.arrears.toStringAsFixed(2),
          student.arrearsByMonth
              .map(
                (due) =>
                    '${_monthName(due.month)} due: ${due.amount.toStringAsFixed(2)}',
              )
              .join('; '),
          student.amountDue.toStringAsFixed(2),
          student.paidTill?.toIso8601String().split('T').first ?? '',
          student.contact ?? '',
          student.overdueCycles.toString(),
        ],
    ];
    final csv =
        '\uFEFF${rows.map((row) => row.map(_csvField).join(',')).join('\r\n')}';

    try {
      await FileSaver.instance.saveFile(
        name: 'fees_report_${report.month}',
        bytes: Uint8List.fromList(utf8.encode(csv)),
        fileExtension: 'csv',
        mimeType: MimeType.csv,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('CSV report exported.')));
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not export CSV: $error')));
    }
  }

  Future<void> _showReminderOptions(
    BuildContext context,
    FeeStudentReportItem student,
    String monthLabel,
  ) async {
    final channel = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.chat_outlined),
              title: const Text('WhatsApp'),
              onTap: () => Navigator.pop(context, 'whatsapp'),
            ),
            ListTile(
              leading: const Icon(Icons.sms_outlined),
              title: const Text('SMS'),
              onTap: () => Navigator.pop(context, 'sms'),
            ),
          ],
        ),
      ),
    );
    if (channel == null || !context.mounted) return;
    await _launchReminder(context, student, monthLabel, channel);
  }

  Future<void> _launchReminder(
    BuildContext context,
    FeeStudentReportItem student,
    String monthLabel,
    String channel,
  ) async {
    final phone = _internationalPhoneNumber(student.contact!);
    if (phone.length < 10) {
      _showMessage(context, 'The contact number is not valid for a reminder.');
      return;
    }
    final message =
        'Hello ${student.name}, your academy fees are pending. '
        '$monthLabel due: ${_formatRupees(student.thisMonthDue)}. '
        'Earlier months due: ${_formatRupees(student.arrears)}. '
        'Total due: ${_formatRupees(student.amountDue)}. '
        'Please contact the academy if you have already paid.';
    final uri = channel == 'whatsapp'
        ? Uri.https('wa.me', '/$phone', {'text': message})
        : Uri(
            scheme: 'sms',
            path: '+$phone',
            queryParameters: {'body': message},
          );
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        _showMessage(context, 'Could not open the $channel app.');
      }
    } on PlatformException catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not open the $channel app: $error');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ReportMonthHeader extends StatelessWidget {
  const _ReportMonthHeader({required this.monthLabel});

  final String monthLabel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.divider),
    ),
    child: Row(
      children: [
        const Icon(Icons.calendar_month_outlined, color: AppColors.navy),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Report month',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                monthLabel,
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      _MetricCard(label: label, value: _formatRupees(amount), color: color);
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      _MetricCard(label: label, value: count.toString(), color: color);
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 160),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.divider),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

class _ReportSectionCard extends StatelessWidget {
  const _ReportSectionCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.divider),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.bodyLarge.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle!,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    ),
  );
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    child: Text(
      message,
      style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final paid = status == 'paid';
    final color = paid ? AppColors.success : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        paid ? 'Paid' : 'Unpaid',
        style: AppTypography.bodySmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MoneyWithNote extends StatelessWidget {
  const _MoneyWithNote({required this.amount, required this.note});

  final double amount;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(_formatRupees(amount)),
      if (note != null)
        Text(
          note!,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
    ],
  );
}

class _AmountDueCell extends StatelessWidget {
  const _AmountDueCell({required this.student, required this.reportMonth});

  final FeeStudentReportItem student;
  final String reportMonth;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        _formatRupees(student.amountDue),
        style: AppTypography.bodyMedium.copyWith(
          color: student.amountDue > 0 ? AppColors.error : AppColors.success,
          fontWeight: FontWeight.w700,
        ),
      ),
      Text(
        'This month due: ${_formatRupees(student.thisMonthDue)}',
        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
      ),
      if (student.arrearsByMonth.isNotEmpty)
        TextButton(
          onPressed: () => _showDueBreakdown(context),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text('Older due: ${_formatRupees(student.arrears)}'),
        ),
    ],
  );

  void _showDueBreakdown(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unpaid fees by month'),
        content: SizedBox(
          width: 360,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${_monthName(reportMonth)} due'),
                trailing: Text(_formatRupees(student.thisMonthDue)),
              ),
              for (final monthDue in student.arrearsByMonth)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${_monthName(monthDue.month)} due'),
                  trailing: Text(_formatRupees(monthDue.amount)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

String _monthQueryValue(DateTime month) =>
    '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';

String _monthName(String monthKey) {
  final parts = monthKey.split('-');
  final date = DateTime(int.parse(parts[0]), int.parse(parts[1]));
  return _monthYearLabel(date);
}

String _monthYearLabel(DateTime month) {
  const names = [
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
  return '${names[month.month - 1]} ${month.year}';
}

String _formatRupees(double amount) {
  final isWholeAmount = amount == amount.truncateToDouble();
  final fixed = amount.toStringAsFixed(isWholeAmount ? 0 : 2);
  final parts = fixed.split('.');
  final digits = parts.first;
  if (digits.length <= 3) return '₹$fixed';
  final lastThree = digits.substring(digits.length - 3);
  final remaining = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  var end = remaining.length;
  while (end > 0) {
    final start = (end - 2).clamp(0, end);
    groups.insert(0, remaining.substring(start, end));
    end = start;
  }
  return '₹${groups.join(',')},$lastThree${parts.length == 2 ? '.${parts[1]}' : ''}';
}

String _modeLabel(String mode) => switch (mode) {
  'upi' => 'UPI',
  'bank_transfer' => 'Bank transfer',
  'cash' => 'Cash',
  'card' => 'Card',
  'other' => 'Other',
  _ => mode,
};

String _csvField(String value) => '"${value.replaceAll('"', '""')}"';

String _internationalPhoneNumber(String contact) {
  final digits = contact.replaceAll(RegExp(r'\D'), '');
  if (contact.trim().startsWith('+')) return digits;
  if (digits.length == 10) return '91$digits';
  if (digits.length == 11 && digits.startsWith('0')) {
    return '91${digits.substring(1)}';
  }
  return digits;
}
