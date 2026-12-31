import '../subjects/domain/subject.dart';

class ValidateForm {
  const ValidateForm({
    required this.name,
    required this.department,
    required this.subjects,
    required this.admissionType,
    required this.learningMode,
    required this.fatherName,
    required this.dob,
    required this.gender,
    required this.educationQualification,
    required this.contact,
    required this.email,
    required this.address,
    required this.feeType,
    this.religion,
    this.caste,
    this.imageUrl,
  });

  final String name;
  final String department;
  final List<SubjectEnrollment> subjects;
  final String admissionType;
  final String learningMode;
  final String fatherName;
  final String dob;
  final String gender;
  final String educationQualification;
  final String contact;
  final String email;
  final String address;
  final String feeType;
  final String? religion;
  final String? caste;
  final String? imageUrl;
}

class ValidateFormValidator {
  static String? validate(ValidateForm form) {
    if (_isEmpty(form.name)) return 'Please enter the student name.';
    if (_isEmpty(form.department)) return 'Please select a department.';
    if (form.subjects.isEmpty || form.subjects.any((s) => !s.isComplete)) {
      return 'Please complete at least one subject enrollment.';
    }
    if (_isEmpty(form.admissionType)) {
      return 'Please select an admission type.';
    }
    if (_isEmpty(form.learningMode)) return 'Please select a learning mode.';
    if (_isEmpty(form.fatherName)) return 'Please enter the father\'s name.';
    if (_isEmpty(form.dob)) return 'Please select the date of birth.';
    if (_isEmpty(form.gender)) return 'Please select a gender.';
    if (_isEmpty(form.educationQualification)) {
      return 'Please enter the education qualification.';
    }
    if (_isEmpty(form.contact)) return 'Please enter a contact number.';
    if (!_isValidPhone(form.contact)) {
      return 'Contact number must contain exactly 10 digits.';
    }
    if (_isEmpty(form.email)) return 'Please enter an email address.';
    if (!_isValidEmail(form.email)) {
      return 'Please enter a valid email address.';
    }
    if (_isEmpty(form.address)) return 'Please enter the address.';
    if (_isEmpty(form.feeType)) return 'Please select a fee type.';
    return null;
  }

  static bool _isEmpty(String? value) => value == null || value.trim().isEmpty;

  static bool _isValidPhone(String phone) =>
      RegExp(r'^[0-9]{10}$').hasMatch(phone);

  static bool _isValidEmail(String email) => RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  ).hasMatch(email);
}
