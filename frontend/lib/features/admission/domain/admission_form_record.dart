import 'package:swaransh_academy/features/subjects/domain/subject.dart';

/// Submitted admission application returned by the API.
class AdmissionFormRecord {
  const AdmissionFormRecord({
    required this.id,
    required this.name,
    required this.department,
    required this.subjects,
    required this.contact,
    required this.email,
    required this.status,
    required this.admissionType,
    required this.learningMode,
    required this.imageUrl,
    this.userId,
    this.feeType,
    this.dob,
    this.fatherName,
    this.gender,
    this.educationQualification,
    this.address,
    this.religion,
    this.caste,
  });

  final int id;
  final String imageUrl;
  final String name;
  final String department;
  final List<SubjectEnrollment> subjects;
  final String contact;
  final String email;
  final String status;
  final String admissionType;
  final String learningMode;
  final String? userId;
  final String? feeType;
  final DateTime? dob;
  final String? fatherName;
  final String? gender;
  final String? educationQualification;
  final String? address;
  final String? religion;
  final String? caste;

  double get fees => totalSubjectFees(subjects);
  String get subjectNames =>
      subjects.map((subject) => subject.subjectName).join(', ');

  factory AdmissionFormRecord.fromJson(Map<String, dynamic> json) =>
      AdmissionFormRecord(
        id: json['id'] as int,
        imageUrl: (json['image_url'] ?? '') as String,
        name: json['name'] as String,
        department: json['department'] as String? ?? '',
        subjects: (json['subjects'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SubjectEnrollment.fromJson)
            .toList(),
        contact: json['contact'] as String? ?? '',
        email: json['email'] as String? ?? '',
        status: json['status'] as String,
        admissionType: json['admission_type'] as String? ?? '',
        learningMode: json['learning_mode'] as String? ?? '',
        userId: json['user_id'] as String?,
        feeType: json['fee_type'] as String?,
        dob: json['dob'] != null ? DateTime.parse(json['dob'] as String) : null,
        fatherName: json['father_name'] as String?,
        gender: json['gender'] as String?,
        educationQualification: json['education_qualification'] as String?,
        address: json['address'] as String?,
        religion: json['religion'] as String?,
        caste: json['caste'] as String?,
      );

  AdmissionFormRecord copyWith({String? status}) => AdmissionFormRecord(
    id: id,
    imageUrl: imageUrl,
    name: name,
    department: department,
    subjects: subjects,
    contact: contact,
    email: email,
    status: status ?? this.status,
    admissionType: admissionType,
    learningMode: learningMode,
    userId: userId,
    feeType: feeType,
    dob: dob,
    fatherName: fatherName,
    gender: gender,
    educationQualification: educationQualification,
    address: address,
    religion: religion,
    caste: caste,
  );
}
