import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';

void main() {
  test('parses fees overview previous due total', () {
    final overview = FeesOverview.fromJson({
      'month': '2027-01',
      'unpaid_students_count': 0,
      'previous_due_amount': 1200,
      'billing_start_date': '2026-12-01',
      'billing_not_tracked': false,
    });

    expect(overview.unpaidStudentsCount, 0);
    expect(overview.previousDueAmount, 1200);
  });

  test('parses course report items and counts', () {
    final report = CoursesReport.fromJson({
      'month': '2026-12',
      'total_active_courses': 8,
      'new_courses_count': 1,
      'new_courses': [
        {
          'id': 14,
          'course_name': 'Violin',
          'created_at': '2026-12-12T08:30:00Z',
        },
      ],
    });

    expect(report.totalActiveCourses, 8);
    expect(report.newCourses.single.courseName, 'Violin');
  });

  test('parses post audience, type counts, and likes', () {
    final report = PostsReport.fromJson({
      'month': '2026-12',
      'posts_created_count': 2,
      'likes_count': 5,
      'posts_by_type': [
        {'post_type': 'text', 'count': 1},
        {'post_type': 'photo', 'count': 1},
      ],
      'latest_posts': [
        {
          'id': '00000000-0000-0000-0000-000000000001',
          'title': 'Recital',
          'post_type': 'photo',
          'audience': 'Violin · Evening',
          'created_at': '2026-12-20T08:30:00Z',
          'like_count': 5,
        },
      ],
    });

    expect(report.postsCreatedCount, 2);
    expect(report.postsByType.last.postType, 'photo');
    expect(report.latestPosts.single.audience, 'Violin · Evening');
    expect(report.latestPosts.single.likeCount, 5);
  });

  test('parses admission comparisons and multiple student subjects', () {
    final report = AdmissionsReport.fromJson({
      'month': '2026-12',
      'new_admissions_count': 3,
      'last_month_new_admissions_count': 2,
      'total_active_students': 12,
      'students_by_subject': [
        {'subject_name': 'Violin', 'student_count': 7},
      ],
      'students_by_batch': [
        {'batch': 'morning', 'student_count': 8},
      ],
      'new_students': [
        {
          'id': 44,
          'name': 'Student One',
          'date_of_joining': '2026-12-05',
          'subjects': [
            {'subject_name': 'Violin', 'batch': 'morning'},
            {'subject_name': 'Piano', 'batch': 'evening'},
          ],
        },
      ],
    });

    expect(report.totalActiveStudents, 12);
    expect(report.newStudents.single.subjects, hasLength(2));
    expect(report.newStudents.single.dateOfJoining, DateTime(2026, 12, 5));
  });

  test('parses fee report totals and stable student IDs', () {
    final report = FeesReport.fromJson({
      'month': '2026-12',
      'billing_start_date': '2026-01-01',
      'billing_not_tracked': false,
      'amount_collected': 3000,
      'amount_pending': 8000,
      'paid_students_count': 2,
      'unpaid_students_count': 1,
      'upcoming_students_count': 3,
      'not_billed_students_count': 4,
      'year_to_date_revenue': 17000,
      'payment_modes': [
        {'mode': 'cash', 'amount': 2000},
      ],
      'recent_payments': [
        {
          'id': 600,
          'student_id': 41,
          'student_name': 'Asha',
          'amount': 1000,
          'paid_on': '2026-12-15T08:30:00Z',
          'mode': 'upi',
        },
      ],
      'overdue_students': [
        {
          'student_id': 41,
          'scholar_no': null,
          'name': 'Asha',
          'subjects': ['Sitar', 'Vocal'],
          'contact': '9876543210',
          'monthly_fee': 1000,
          'monthly_fee_note': 'Monthly equivalent from quarterly plan',
          'amount_due': 8000,
          'this_month_due': 1000,
          'previous_due': 7000,
          'previous_due_by_month': [
            {'month': '2026-11', 'amount': 1000},
          ],
          'paid_till': null,
          'due_date': '2026-12-15',
          'status': 'unpaid',
          'overdue_cycles': 2,
        },
      ],
      'students': [],
    });

    expect(report.amountPending, 8000);
    expect(report.billingStartDate, DateTime(2026, 1, 1));
    expect(report.upcomingStudentsCount, 3);
    expect(report.yearToDateRevenue, 17000);
    expect(report.overdueStudents.single.studentId, 41);
    expect(report.overdueStudents.single.scholarNo, isNull);
    expect(
      report.overdueStudents.single.previousDueByMonth.single.month,
      '2026-11',
    );
    expect(report.recentPayments.single.studentId, 41);
  });
}
