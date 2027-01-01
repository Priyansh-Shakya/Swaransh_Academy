import 'package:flutter_test/flutter_test.dart';
import 'package:swaransh_academy/features/students/domain/student.dart';
import 'package:swaransh_academy/features/admission/domain/admission_form_state.dart';
import 'package:swaransh_academy/features/admission/domain/admission_form_record.dart';
import 'package:swaransh_academy/features/subjects/domain/subject.dart';

void main() {
  test('serializes every enrollment field and accepts a zero fee', () {
    const enrollment = SubjectEnrollment(
      subjectId: 7,
      subjectName: 'Violin',
      batch: 'evening',
      startTime: '16:00',
      endTime: '17:00',
      fee: 0,
    );

    expect(enrollment.isComplete, isTrue);
    expect(enrollment.toJson(), {
      'subject_id': 7,
      'subject_name': 'Violin',
      'batch': 'evening',
      'start_time': '16:00',
      'end_time': '17:00',
      'fee': 0,
    });
  });

  test('distinguishes an unset fee and sums recurring subject fees', () {
    const first = SubjectEnrollment(
      subjectId: 1,
      subjectName: 'Piano',
      batch: 'morning',
      startTime: '09:00',
      endTime: '10:00',
    );
    const second = SubjectEnrollment(fee: 1250);

    expect(first.isComplete, isFalse);
    expect(totalSubjectFees([first.copyWith(fee: 0), second]), 1250);
  });

  test(
    'parses API decimal-string subject fees for student and admission lists',
    () {
      final subjectData = {
        'subject_id': 7,
        'subject_name': 'Violin',
        'batch': 'evening',
        'start_time': '16:00:00',
        'end_time': '17:00:00',
        'fee': '2500.00',
      };

      final student = Student.fromJson({
        'id': 1,
        'name': 'Student',
        'admission_type': 'regular',
        'learning_mode': 'offline',
        'department': 'music',
        'subjects': [subjectData],
      });
      final admission = AdmissionFormRecord.fromJson({
        'id': 2,
        'name': 'Applicant',
        'department': 'music',
        'subjects': [subjectData],
        'contact': '9876543210',
        'email': 'applicant@example.test',
        'status': 'pending',
        'admission_type': 'regular',
        'learning_mode': 'offline',
        'image_url': '',
      });

      expect(student.subjects.single.fee, 2500);
      expect(admission.subjects.single.fee, 2500);
    },
  );

  test('rejects end times that are not later than the start time', () {
    const invalid = SubjectEnrollment(
      subjectId: 8,
      batch: 'evening',
      startTime: '19:54:00',
      endTime: '18:54:00',
      fee: 2500,
    );
    const valid = SubjectEnrollment(
      subjectId: 8,
      batch: 'evening',
      startTime: '19:54:00',
      endTime: '19:54:00.000001',
      fee: 2500,
    );

    expect(invalid.hasValidTimeRange, isFalse);
    expect(invalid.isComplete, isFalse);
    expect(valid.hasValidTimeRange, isTrue);
  });

  test('migrates a legacy single-subject admission draft', () {
    final state = AdmissionFormState.fromJson({
      'subject': 'Violin',
      'batch': 'evening',
      'start_time': '16:00',
      'end_time': '17:00',
      'fees': 800,
    });

    expect(state.subjects, hasLength(1));
    expect(state.subjects.single.subjectName, 'Violin');
    expect(state.subjects.single.fee, 800);
  });

  test('student writes use subjects instead of legacy enrollment fields', () {
    const student = CreateStudent(
      name: 'Student',
      admissionType: 'regular',
      learningMode: 'offline',
      department: 'music',
      subjects: [
        SubjectEnrollment(
          subjectId: 7,
          subjectName: 'Violin',
          batch: 'evening',
          startTime: '16:00',
          endTime: '17:00',
          fee: 0,
        ),
      ],
      status: 'active',
      dob: '2010-01-01',
      fatherName: 'Parent',
      gender: 'female',
      educationQualification: 'high_school',
      email: 'student@example.test',
      address: 'Academy',
      dateOfJoining: '2026-01-01',
      feeType: 'monthly',
    );

    final json = student.toJson();
    expect(json['subjects'], hasLength(1));
    expect(json['fee_type'], 'monthly');
    expect(json.containsKey('subject'), isFalse);
    expect(json.containsKey('fees'), isFalse);
    expect(json.containsKey('batch'), isFalse);
  });
}
