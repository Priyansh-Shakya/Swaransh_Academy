import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/theme/app_colors.dart';
import 'package:swaransh_academy/Core/theme/app_spacing.dart';
import 'package:swaransh_academy/Core/theme/app_typography.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';

Widget reportAsyncContent<T>({
  required AsyncValue<T> report,
  required VoidCallback onRetry,
  required Widget Function(T data) builder,
}) => report.when(
  loading: () => const Padding(
    padding: EdgeInsets.all(AppSpacing.xl),
    child: Center(child: CircularProgressIndicator(color: AppColors.navy)),
  ),
  error: (error, _) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Column(
      children: [
        Text('Could not load this report: $error'),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    ),
  ),
  data: builder,
);

class CoursesReportDetails extends StatelessWidget {
  const CoursesReportDetails({super.key, required this.report});

  final CoursesReport report;

  @override
  Widget build(BuildContext context) => _ReportPanel(
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _MetricCard(
            label: 'Total active courses',
            value: report.totalActiveCourses,
            color: AppColors.navy,
          ),
          _MetricCard(
            label: 'Added this month',
            value: report.newCoursesCount,
            color: AppColors.success,
          ),
        ],
      ),
      const _ReportHeading('New courses'),
      if (report.newCourses.isEmpty)
        const _EmptyReportList()
      else
        for (final course in report.newCourses)
          _ReportListRow(
            icon: Icons.menu_book_outlined,
            title: course.courseName,
            subtitle:
                'Added ${MaterialLocalizations.of(context).formatMediumDate(course.createdAt)}',
          ),
    ],
  );
}

class PostsReportDetails extends StatelessWidget {
  const PostsReportDetails({super.key, required this.report});

  final PostsReport report;

  @override
  Widget build(BuildContext context) => _ReportPanel(
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _MetricCard(
            label: 'Posts this month',
            value: report.postsCreatedCount,
            color: AppColors.success,
          ),
          _MetricCard(
            label: 'Likes on these posts',
            value: report.likesCount,
            color: AppColors.navy,
          ),
        ],
      ),
      const _ReportHeading('Posts by type'),
      if (report.postsByType.isEmpty)
        const _EmptyReportList()
      else
        for (final item in report.postsByType)
          _ReportListRow(
            icon: item.postType == 'photo'
                ? Icons.photo_outlined
                : Icons.notes_rounded,
            title: item.postType == 'photo'
                ? 'Photos'
                : _capitalize(item.postType),
            trailing: item.count.toString(),
          ),
      const _ReportHeading('Latest posts'),
      if (report.latestPosts.isEmpty)
        const _EmptyReportList()
      else
        for (final post in report.latestPosts)
          _ReportListRow(
            icon: post.postType == 'photo'
                ? Icons.photo_outlined
                : Icons.dynamic_feed_outlined,
            title: post.title,
            subtitle:
                '${post.audience} · ${MaterialLocalizations.of(context).formatMediumDate(post.createdAt)}',
            trailing: '${post.likeCount} likes',
          ),
    ],
  );
}

class AdmissionsReportDetails extends StatelessWidget {
  const AdmissionsReportDetails({super.key, required this.report});

  final AdmissionsReport report;

  @override
  Widget build(BuildContext context) {
    final change =
        report.newAdmissionsCount - report.lastMonthNewAdmissionsCount;
    final changeColor = change > 0
        ? AppColors.success
        : change < 0
        ? AppColors.error
        : AppColors.textSecondary;
    final changeLabel = change > 0
        ? '+$change vs last month'
        : change < 0
        ? '$change vs last month'
        : 'No change from last month';

    return _ReportPanel(
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _MetricCard(
              label: 'New admissions',
              value: report.newAdmissionsCount,
              color: changeColor,
            ),
            _MetricCard(
              label: 'Last month',
              value: report.lastMonthNewAdmissionsCount,
              color: AppColors.navy,
            ),
            _MetricCard(
              label: 'Active students',
              value: report.totalActiveStudents,
              color: AppColors.success,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Row(
            children: [
              Icon(
                change > 0
                    ? Icons.trending_up
                    : change < 0
                    ? Icons.trending_down
                    : Icons.trending_flat,
                color: changeColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                changeLabel,
                style: AppTypography.bodyMedium.copyWith(
                  color: changeColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const _ReportHeading('Active students by subject'),
        if (report.studentsBySubject.isEmpty)
          const _EmptyReportList()
        else
          for (final item in report.studentsBySubject)
            _ReportListRow(
              icon: Icons.music_note_outlined,
              title: item.subjectName,
              trailing: item.studentCount.toString(),
            ),
        const _ReportHeading('Active students by batch'),
        if (report.studentsByBatch.isEmpty)
          const _EmptyReportList()
        else
          for (final item in report.studentsByBatch)
            _ReportListRow(
              icon: Icons.schedule_outlined,
              title: _capitalize(item.batch),
              trailing: item.studentCount.toString(),
            ),
        const _ReportHeading('New students'),
        if (report.newStudents.isEmpty)
          const _EmptyReportList()
        else
          for (final student in report.newStudents)
            _ReportListRow(
              icon: Icons.person_outline,
              title: student.name,
              subtitle: [
                if (student.subjects.isNotEmpty)
                  student.subjects
                      .map(
                        (subject) =>
                            '${subject.subjectName} (${_capitalize(subject.batch)})',
                      )
                      .join(' · '),
                'Joined ${MaterialLocalizations.of(context).formatMediumDate(student.dateOfJoining)}',
              ].join(' · '),
            ),
      ],
    );
  }
}

class _ReportPanel extends StatelessWidget {
  const _ReportPanel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      0,
      AppSpacing.md,
      AppSpacing.md,
    ),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.divider),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 140),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.22)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: AppTypography.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _ReportHeading extends StatelessWidget {
  const _ReportHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
    child: Text(
      title,
      style: AppTypography.bodyLarge.copyWith(
        color: AppColors.navy,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _ReportListRow extends StatelessWidget {
  const _ReportListRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    dense: true,
    leading: Icon(icon, color: AppColors.navy),
    title: Text(title, style: AppTypography.bodyMedium),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: trailing == null
        ? null
        : Text(
            trailing!,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
  );
}

class _EmptyReportList extends StatelessWidget {
  const _EmptyReportList();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    child: Text(
      'No records for this month.',
      style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
    ),
  );
}

String _capitalize(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
