import 'package:swaransh_academy/features/subjects/domain/subject.dart';

/// One student can be enrolled in multiple subjects, each with its own
/// schedule and recurring fee. Fee frequency remains student-wide.
class Student {
  const Student({
    this.id,
    required this.name,
    required this.admissionType,
    required this.learningMode,
    required this.department,
    this.subjects = const [],
    this.userId,
    this.imageUrl,
    this.status,
    this.dob,
    this.fatherName,
    this.gender,
    this.educationQualification,
    this.contact,
    this.email,
    this.address,
    this.religion,
    this.caste,
    this.scholarNo,
    this.dateOfJoining,
    this.feeType,
    this.feePaidTill,
  });

  final int? id;
  final String name;
  final String admissionType;
  final String learningMode;
  final String department;
  final List<SubjectEnrollment> subjects;
  final String? userId;
  final String? imageUrl;
  final String? status;
  final String? dob;
  final String? fatherName;
  final String? gender;
  final String? educationQualification;
  final String? contact;
  final String? email;
  final String? address;
  final String? religion;
  final String? caste;
  final String? scholarNo;
  final String? dateOfJoining;
  final String? feeType;
  final String? feePaidTill;

  double get fees => totalSubjectFees(subjects);
  bool get isFullShape => status != null;

  Student copyWith({
    String? name,
    String? admissionType,
    String? learningMode,
    String? department,
    List<SubjectEnrollment>? subjects,
    String? userId,
    String? imageUrl,
    String? status,
    String? dob,
    String? fatherName,
    String? gender,
    String? educationQualification,
    String? contact,
    String? email,
    String? address,
    String? religion,
    String? caste,
    String? scholarNo,
    String? dateOfJoining,
    String? feeType,
    String? feePaidTill,
  }) => Student(
    id: id,
    name: name ?? this.name,
    admissionType: admissionType ?? this.admissionType,
    learningMode: learningMode ?? this.learningMode,
    department: department ?? this.department,
    subjects: subjects ?? this.subjects,
    userId: userId ?? this.userId,
    imageUrl: imageUrl ?? this.imageUrl,
    status: status ?? this.status,
    dob: dob ?? this.dob,
    fatherName: fatherName ?? this.fatherName,
    gender: gender ?? this.gender,
    educationQualification:
        educationQualification ?? this.educationQualification,
    contact: contact ?? this.contact,
    email: email ?? this.email,
    address: address ?? this.address,
    religion: religion ?? this.religion,
    caste: caste ?? this.caste,
    scholarNo: scholarNo ?? this.scholarNo,
    dateOfJoining: dateOfJoining ?? this.dateOfJoining,
    feeType: feeType ?? this.feeType,
    feePaidTill: feePaidTill ?? this.feePaidTill,
  );

  factory Student.fromJson(Map<String, dynamic> json) => Student(
    id: json['id'] as int?,
    name: json['name']?.toString() ?? '',
    admissionType: json['admission_type']?.toString() ?? '',
    learningMode: json['learning_mode']?.toString() ?? '',
    department: json['department']?.toString() ?? '',
    subjects: (json['subjects'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(SubjectEnrollment.fromJson)
        .toList(),
    userId: json['user_id']?.toString(),
    imageUrl: json['image_url']?.toString(),
    status: json['status']?.toString(),
    dob: json['dob']?.toString(),
    fatherName: json['father_name']?.toString(),
    gender: json['gender']?.toString(),
    educationQualification: json['education_qualification']?.toString(),
    contact: json['contact']?.toString(),
    email: json['email']?.toString(),
    address: json['address']?.toString(),
    religion: json['religion']?.toString(),
    caste: json['caste']?.toString(),
    scholarNo: json['scholar_no']?.toString(),
    dateOfJoining: json['date_of_joining']?.toString(),
    feeType: json['fee_type']?.toString(),
    feePaidTill: json['fee_paid_till']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'admission_type': admissionType,
    'learning_mode': learningMode,
    'department': department,
    'subjects': subjects.map((subject) => subject.toJson()).toList(),
    'user_id': userId,
    'image_url': imageUrl,
    'status': status,
    'dob': dob,
    'father_name': fatherName,
    'gender': gender,
    'education_qualification': educationQualification,
    'contact': contact,
    'email': email,
    'address': address,
    'religion': religion,
    'caste': caste,
    'scholar_no': scholarNo,
    'date_of_joining': dateOfJoining,
    'fee_type': feeType,
    'fee_paid_till': feePaidTill,
  };
}

class CreateStudent {
  const CreateStudent({
    required this.name,
    required this.admissionType,
    required this.learningMode,
    required this.department,
    required this.subjects,
    required this.status,
    required this.dob,
    required this.fatherName,
    required this.gender,
    required this.educationQualification,
    required this.email,
    required this.address,
    required this.dateOfJoining,
    required this.feeType,
    this.userId,
    this.imageUrl,
    this.contact,
    this.religion,
    this.caste,
  });

  final String name;
  final String admissionType;
  final String learningMode;
  final String department;
  final List<SubjectEnrollment> subjects;
  final String? userId;
  final String? imageUrl;
  final String status;
  final String dob;
  final String fatherName;
  final String gender;
  final String educationQualification;
  final String? contact;
  final String email;
  final String address;
  final String? religion;
  final String? caste;
  final String dateOfJoining;
  final String feeType;

  Map<String, dynamic> toJson() => {
    'name': name,
    'admission_type': admissionType,
    'learning_mode': learningMode,
    'department': department,
    'subjects': subjects.map((subject) => subject.toJson()).toList(),
    'user_id': userId,
    'image_url': imageUrl,
    'status': status,
    'dob': dob,
    'father_name': fatherName,
    'gender': gender,
    'education_qualification': educationQualification,
    'contact': contact,
    'email': email,
    'address': address,
    'religion': religion,
    'caste': caste,
    'date_of_joining': dateOfJoining,
    'fee_type': feeType,
  };
}
