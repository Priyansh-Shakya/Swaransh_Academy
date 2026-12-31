import 'package:swaransh_academy/features/subjects/domain/subject.dart';

/// In-progress admission data persisted across the funnel screens.
class AdmissionFormState {
  const AdmissionFormState({
    this.draftId = '',
    this.imageUrl = '',
    this.name = '',
    this.department = '',
    this.subjects = const [],
    this.admissionType = '',
    this.learningMode = '',
    this.fatherName = '',
    this.dob = '',
    this.gender,
    this.educationQualification,
    this.contact = '',
    this.email = '',
    this.address = '',
    this.religion = '',
    this.caste = '',
    this.feeType,
    this.prefillDepartment,
    this.prefillSubject,
    this.isSubmitting = false,
    this.submittedFormId,
  });

  final String draftId;
  final String imageUrl;
  final String name;
  final String department;
  final List<SubjectEnrollment> subjects;
  final String admissionType;
  final String learningMode;
  final String fatherName;
  final String dob;
  final String? gender;
  final String? educationQualification;
  final String contact;
  final String email;
  final String address;
  final String religion;
  final String caste;
  final String? feeType;
  final String? prefillDepartment;
  final String? prefillSubject;
  final bool isSubmitting;
  final int? submittedFormId;

  double get fees => totalSubjectFees(subjects);

  AdmissionFormState copyWith({
    String? draftId,
    String? imageUrl,
    String? name,
    String? department,
    List<SubjectEnrollment>? subjects,
    String? admissionType,
    String? learningMode,
    String? fatherName,
    String? dob,
    String? gender,
    String? educationQualification,
    String? contact,
    String? email,
    String? address,
    String? religion,
    String? caste,
    String? feeType,
    String? prefillDepartment,
    String? prefillSubject,
    bool? isSubmitting,
    int? submittedFormId,
  }) => AdmissionFormState(
    draftId: draftId ?? this.draftId,
    imageUrl: imageUrl ?? this.imageUrl,
    name: name ?? this.name,
    department: department ?? this.department,
    subjects: subjects ?? this.subjects,
    admissionType: admissionType ?? this.admissionType,
    learningMode: learningMode ?? this.learningMode,
    fatherName: fatherName ?? this.fatherName,
    dob: dob ?? this.dob,
    gender: gender ?? this.gender,
    educationQualification:
        educationQualification ?? this.educationQualification,
    contact: contact ?? this.contact,
    email: email ?? this.email,
    address: address ?? this.address,
    religion: religion ?? this.religion,
    caste: caste ?? this.caste,
    feeType: feeType ?? this.feeType,
    prefillDepartment: prefillDepartment ?? this.prefillDepartment,
    prefillSubject: prefillSubject ?? this.prefillSubject,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    submittedFormId: submittedFormId ?? this.submittedFormId,
  );

  bool get isEmpty => name.isEmpty && contact.isEmpty && email.isEmpty;

  factory AdmissionFormState.fromJson(Map<String, dynamic> json) {
    final subjects = (json['subjects'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SubjectEnrollment.fromJson)
        .toList();
    if (subjects.isEmpty && (json['subject'] as String? ?? '').isNotEmpty) {
      subjects.add(
        SubjectEnrollment(
          subjectName: json['subject'] as String,
          batch: json['batch'] as String? ?? '',
          startTime: json['start_time'] as String? ?? '',
          endTime: json['end_time'] as String? ?? '',
          fee: (json['fees'] as num?)?.toDouble(),
        ),
      );
    }

    return AdmissionFormState(
      draftId: json['draft_id'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      name: json['name'] as String? ?? '',
      fatherName: json['father_name'] as String? ?? '',
      dob: json['dob'] as String? ?? '',
      gender: json['gender'] as String?,
      educationQualification: json['education_qualification'] as String?,
      contact: json['contact'] as String? ?? '',
      email: json['email'] as String? ?? '',
      address: json['address'] as String? ?? '',
      religion: json['religion'] as String? ?? '',
      caste: json['caste'] as String? ?? '',
      department: json['department'] as String? ?? '',
      subjects: subjects,
      admissionType: json['admission_type'] as String? ?? '',
      learningMode: json['learning_mode'] as String? ?? '',
      feeType: json['fee_type'] as String?,
      prefillDepartment: json['prefill_department'] as String?,
      prefillSubject: json['prefill_subject'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'draft_id': draftId,
    'image_url': imageUrl,
    'name': name,
    'father_name': fatherName,
    'dob': dob.isEmpty ? null : dob,
    'gender': gender,
    'education_qualification': educationQualification,
    'contact': contact,
    'email': email,
    'address': address,
    'religion': religion.isEmpty ? null : religion,
    'caste': caste.isEmpty ? null : caste,
    'department': department,
    'subjects': subjects.map((subject) => subject.toJson()).toList(),
    'admission_type': admissionType,
    'learning_mode': learningMode,
    'fee_type': feeType,
    'prefill_department': prefillDepartment,
    'prefill_subject': prefillSubject,
  };
}
