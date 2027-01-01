class Subject {
  const Subject({required this.id, required this.name, this.isActive = true});

  final int id;
  final String name;
  final bool isActive;

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
    id: json['id'] as int,
    name: json['name'] as String,
    isActive: json['is_active'] as bool? ?? true,
  );
}

class SubjectEnrollment {
  const SubjectEnrollment({
    this.subjectId,
    this.subjectName = '',
    this.batch = '',
    this.startTime = '',
    this.endTime = '',
    this.fee,
    this.clientId,
  });

  final int? subjectId;
  final String subjectName;
  final String batch;
  final String startTime;
  final String endTime;
  final double? fee;
  final String? clientId;

  SubjectEnrollment copyWith({
    int? subjectId,
    String? subjectName,
    String? batch,
    String? startTime,
    String? endTime,
    double? fee,
    bool clearSubject = false,
    bool clearFee = false,
    String? clientId,
  }) => SubjectEnrollment(
    subjectId: clearSubject ? null : subjectId ?? this.subjectId,
    subjectName: clearSubject ? '' : subjectName ?? this.subjectName,
    batch: batch ?? this.batch,
    startTime: startTime ?? this.startTime,
    endTime: endTime ?? this.endTime,
    fee: clearFee ? null : fee ?? this.fee,
    clientId: clientId ?? this.clientId,
  );

  factory SubjectEnrollment.fromJson(Map<String, dynamic> json) =>
      SubjectEnrollment(
        subjectId: json['subject_id'] as int?,
        subjectName: json['subject_name']?.toString() ?? '',
        batch: json['batch']?.toString() ?? '',
        startTime: json['start_time']?.toString() ?? '',
        endTime: json['end_time']?.toString() ?? '',
        fee: _parseFee(json['fee']),
      );

  Map<String, dynamic> toJson() => {
    if (subjectId != null) 'subject_id': subjectId,
    'subject_name': subjectName,
    'batch': batch,
    'start_time': startTime,
    'end_time': endTime,
    'fee': fee ?? 0,
  };

  bool get hasValidTimeRange {
    final start = _timeOfDayMicros(startTime);
    final end = _timeOfDayMicros(endTime);
    return start != null && end != null && end > start;
  }

  bool get isComplete =>
      subjectId != null &&
      batch.isNotEmpty &&
      startTime.isNotEmpty &&
      endTime.isNotEmpty &&
      hasValidTimeRange &&
      fee != null &&
      fee! >= 0;
}

double? _parseFee(Object? value) => switch (value) {
  null => null,
  num fee => fee.toDouble(),
  String fee => double.parse(fee),
  _ => throw FormatException('Expected a numeric subject fee, got $value'),
};

int? _timeOfDayMicros(String value) {
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})(?::(\d{2})(?:\.(\d{1,6}))?)?$',
  ).firstMatch(value.trim());
  if (match == null) return null;

  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final second = int.parse(match.group(3) ?? '0');
  if (hour > 23 || minute > 59 || second > 59) return null;

  final microseconds = int.parse((match.group(4) ?? '').padRight(6, '0'));
  return ((hour * 60 + minute) * 60 + second) * 1000000 + microseconds;
}

double totalSubjectFees(Iterable<SubjectEnrollment> subjects) =>
    subjects.fold(0, (total, enrollment) => total + (enrollment.fee ?? 0));
