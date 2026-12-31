import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/dio_client/dio_client_provider.dart';
import 'package:swaransh_academy/features/subjects/domain/subject.dart';

class SubjectsApiService {
  const SubjectsApiService(this._dio);

  final Dio _dio;

  Future<List<Subject>> getSubjects() async {
    final response = await _dio.get('/subjects');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Expected /subjects to return a list');
    }
    return data
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException(
              'Expected each /subjects entry to be an object',
            );
          }
          return Subject.fromJson(item);
        })
        .where((subject) => subject.isActive)
        .toList();
  }
}

final subjectsApiServiceProvider = Provider<SubjectsApiService>(
  (ref) => SubjectsApiService(ref.watch(dioProvider)),
);

final subjectsProvider = FutureProvider<List<Subject>>(
  (ref) => ref.watch(subjectsApiServiceProvider).getSubjects(),
);
