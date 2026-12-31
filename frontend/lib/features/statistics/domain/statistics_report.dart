class CoursesReport {
  const CoursesReport({
    required this.month,
    required this.totalActiveCourses,
    required this.newCoursesCount,
    required this.newCourses,
  });

  final String month;
  final int totalActiveCourses;
  final int newCoursesCount;
  final List<CourseReportItem> newCourses;

  factory CoursesReport.fromJson(Map<String, dynamic> json) => CoursesReport(
    month: json['month'] as String,
    totalActiveCourses: (json['total_active_courses'] as num).toInt(),
    newCoursesCount: (json['new_courses_count'] as num).toInt(),
    newCourses: _readList(
      json,
      'new_courses',
    ).map(CourseReportItem.fromJson).toList(),
  );
}

class CourseReportItem {
  const CourseReportItem({
    required this.id,
    required this.courseName,
    required this.createdAt,
  });

  final int id;
  final String courseName;
  final DateTime createdAt;

  factory CourseReportItem.fromJson(Map<String, dynamic> json) =>
      CourseReportItem(
        id: json['id'] as int,
        courseName: json['course_name'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class PostsReport {
  const PostsReport({
    required this.month,
    required this.postsCreatedCount,
    required this.likesCount,
    required this.postsByType,
    required this.latestPosts,
  });

  final String month;
  final int postsCreatedCount;
  final int likesCount;
  final List<PostTypeCount> postsByType;
  final List<PostReportItem> latestPosts;

  factory PostsReport.fromJson(Map<String, dynamic> json) => PostsReport(
    month: json['month'] as String,
    postsCreatedCount: (json['posts_created_count'] as num).toInt(),
    likesCount: (json['likes_count'] as num).toInt(),
    postsByType: _readList(
      json,
      'posts_by_type',
    ).map(PostTypeCount.fromJson).toList(),
    latestPosts: _readList(
      json,
      'latest_posts',
    ).map(PostReportItem.fromJson).toList(),
  );
}

class PostTypeCount {
  const PostTypeCount({required this.postType, required this.count});

  final String postType;
  final int count;

  factory PostTypeCount.fromJson(Map<String, dynamic> json) => PostTypeCount(
    postType: json['post_type'] as String,
    count: (json['count'] as num).toInt(),
  );
}

class PostReportItem {
  const PostReportItem({
    required this.id,
    required this.title,
    required this.postType,
    required this.audience,
    required this.createdAt,
    required this.likeCount,
  });

  final String id;
  final String title;
  final String postType;
  final String audience;
  final DateTime createdAt;
  final int likeCount;

  factory PostReportItem.fromJson(Map<String, dynamic> json) => PostReportItem(
    id: json['id'] as String,
    title: json['title'] as String,
    postType: json['post_type'] as String,
    audience: json['audience'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    likeCount: (json['like_count'] as num).toInt(),
  );
}

class AdmissionsReport {
  const AdmissionsReport({
    required this.month,
    required this.newAdmissionsCount,
    required this.lastMonthNewAdmissionsCount,
    required this.totalActiveStudents,
    required this.studentsBySubject,
    required this.studentsByBatch,
    required this.newStudents,
  });

  final String month;
  final int newAdmissionsCount;
  final int lastMonthNewAdmissionsCount;
  final int totalActiveStudents;
  final List<SubjectStudentCount> studentsBySubject;
  final List<BatchStudentCount> studentsByBatch;
  final List<NewStudentReportItem> newStudents;

  factory AdmissionsReport.fromJson(Map<String, dynamic> json) =>
      AdmissionsReport(
        month: json['month'] as String,
        newAdmissionsCount: (json['new_admissions_count'] as num).toInt(),
        lastMonthNewAdmissionsCount:
            (json['last_month_new_admissions_count'] as num).toInt(),
        totalActiveStudents: (json['total_active_students'] as num).toInt(),
        studentsBySubject: _readList(
          json,
          'students_by_subject',
        ).map(SubjectStudentCount.fromJson).toList(),
        studentsByBatch: _readList(
          json,
          'students_by_batch',
        ).map(BatchStudentCount.fromJson).toList(),
        newStudents: _readList(
          json,
          'new_students',
        ).map(NewStudentReportItem.fromJson).toList(),
      );
}

class SubjectStudentCount {
  const SubjectStudentCount({
    required this.subjectName,
    required this.studentCount,
  });

  final String subjectName;
  final int studentCount;

  factory SubjectStudentCount.fromJson(Map<String, dynamic> json) =>
      SubjectStudentCount(
        subjectName: json['subject_name'] as String,
        studentCount: (json['student_count'] as num).toInt(),
      );
}

class BatchStudentCount {
  const BatchStudentCount({required this.batch, required this.studentCount});

  final String batch;
  final int studentCount;

  factory BatchStudentCount.fromJson(Map<String, dynamic> json) =>
      BatchStudentCount(
        batch: json['batch'] as String,
        studentCount: (json['student_count'] as num).toInt(),
      );
}

class NewStudentReportItem {
  const NewStudentReportItem({
    required this.id,
    required this.name,
    required this.dateOfJoining,
    required this.subjects,
  });

  final int id;
  final String name;
  final DateTime dateOfJoining;
  final List<StudentSubjectReportItem> subjects;

  factory NewStudentReportItem.fromJson(Map<String, dynamic> json) =>
      NewStudentReportItem(
        id: json['id'] as int,
        name: json['name'] as String,
        dateOfJoining: DateTime.parse(json['date_of_joining'] as String),
        subjects: _readList(
          json,
          'subjects',
        ).map(StudentSubjectReportItem.fromJson).toList(),
      );
}

class StudentSubjectReportItem {
  const StudentSubjectReportItem({
    required this.subjectName,
    required this.batch,
  });

  final String subjectName;
  final String batch;

  factory StudentSubjectReportItem.fromJson(Map<String, dynamic> json) =>
      StudentSubjectReportItem(
        subjectName: json['subject_name'] as String,
        batch: json['batch'] as String,
      );
}

class FeesOverview {
  const FeesOverview({required this.month, required this.unpaidStudentsCount});

  final String month;
  final int unpaidStudentsCount;

  factory FeesOverview.fromJson(Map<String, dynamic> json) => FeesOverview(
    month: json['month'] as String,
    unpaidStudentsCount: (json['unpaid_students_count'] as num).toInt(),
  );
}

class FeesReport {
  const FeesReport({
    required this.month,
    required this.amountCollected,
    required this.amountPending,
    required this.paidStudentsCount,
    required this.unpaidStudentsCount,
    required this.yearToDateRevenue,
    required this.paymentModes,
    required this.recentPayments,
    required this.overdueStudents,
    required this.students,
  });

  final String month;
  final double amountCollected;
  final double amountPending;
  final int paidStudentsCount;
  final int unpaidStudentsCount;
  final double yearToDateRevenue;
  final List<FeePaymentModeSummary> paymentModes;
  final List<RecentFeePayment> recentPayments;
  final List<FeeStudentReportItem> overdueStudents;
  final List<FeeStudentReportItem> students;

  factory FeesReport.fromJson(Map<String, dynamic> json) => FeesReport(
    month: json['month'] as String,
    amountCollected: (json['amount_collected'] as num).toDouble(),
    amountPending: (json['amount_pending'] as num).toDouble(),
    paidStudentsCount: (json['paid_students_count'] as num).toInt(),
    unpaidStudentsCount: (json['unpaid_students_count'] as num).toInt(),
    yearToDateRevenue: (json['year_to_date_revenue'] as num).toDouble(),
    paymentModes: _readList(
      json,
      'payment_modes',
    ).map(FeePaymentModeSummary.fromJson).toList(),
    recentPayments: _readList(
      json,
      'recent_payments',
    ).map(RecentFeePayment.fromJson).toList(),
    overdueStudents: _readList(
      json,
      'overdue_students',
    ).map(FeeStudentReportItem.fromJson).toList(),
    students: _readList(
      json,
      'students',
    ).map(FeeStudentReportItem.fromJson).toList(),
  );
}

class FeePaymentModeSummary {
  const FeePaymentModeSummary({required this.mode, required this.amount});

  final String mode;
  final double amount;

  factory FeePaymentModeSummary.fromJson(Map<String, dynamic> json) =>
      FeePaymentModeSummary(
        mode: json['mode'] as String,
        amount: (json['amount'] as num).toDouble(),
      );
}

class RecentFeePayment {
  const RecentFeePayment({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.amount,
    required this.paidOn,
    required this.mode,
  });

  final int id;
  final int studentId;
  final String studentName;
  final double amount;
  final DateTime paidOn;
  final String mode;

  factory RecentFeePayment.fromJson(Map<String, dynamic> json) =>
      RecentFeePayment(
        id: json['id'] as int,
        studentId: json['student_id'] as int,
        studentName: json['student_name'] as String,
        amount: (json['amount'] as num).toDouble(),
        paidOn: DateTime.parse(json['paid_on'] as String),
        mode: json['mode'] as String,
      );
}

class FeeMonthDue {
  const FeeMonthDue({required this.month, required this.amount});

  final String month;
  final double amount;

  factory FeeMonthDue.fromJson(Map<String, dynamic> json) => FeeMonthDue(
    month: json['month'] as String,
    amount: (json['amount'] as num).toDouble(),
  );
}

class FeeStudentReportItem {
  const FeeStudentReportItem({
    required this.studentId,
    required this.scholarNo,
    required this.name,
    required this.subjects,
    required this.contact,
    required this.monthlyFee,
    required this.monthlyFeeNote,
    required this.amountDue,
    required this.thisMonthDue,
    required this.arrears,
    required this.arrearsByMonth,
    required this.paidTill,
    required this.status,
    required this.overdueCycles,
  });

  final int studentId;
  final String? scholarNo;
  final String name;
  final List<String> subjects;
  final String? contact;
  final double monthlyFee;
  final String? monthlyFeeNote;
  final double amountDue;
  final double thisMonthDue;
  final double arrears;
  final List<FeeMonthDue> arrearsByMonth;
  final DateTime? paidTill;
  final String status;
  final int overdueCycles;

  factory FeeStudentReportItem.fromJson(Map<String, dynamic> json) =>
      FeeStudentReportItem(
        studentId: json['student_id'] as int,
        scholarNo: json['scholar_no']?.toString(),
        name: json['name'] as String,
        subjects: (json['subjects'] as List<dynamic>? ?? const [])
            .map((item) => item as String)
            .toList(),
        contact: json['contact']?.toString(),
        monthlyFee: (json['monthly_fee'] as num).toDouble(),
        monthlyFeeNote: json['monthly_fee_note'] as String?,
        amountDue: (json['amount_due'] as num).toDouble(),
        thisMonthDue: (json['this_month_due'] as num).toDouble(),
        arrears: (json['arrears'] as num).toDouble(),
        arrearsByMonth: _readList(
          json,
          'arrears_by_month',
        ).map(FeeMonthDue.fromJson).toList(),
        paidTill: json['paid_till'] == null
            ? null
            : DateTime.parse(json['paid_till'] as String),
        status: json['status'] as String,
        overdueCycles: (json['overdue_cycles'] as num).toInt(),
      );
}

List<Map<String, dynamic>> _readList(Map<String, dynamic> json, String key) =>
    (json[key] as List<dynamic>? ?? const [])
        .map((item) => (item as Map).cast<String, dynamic>())
        .toList();
