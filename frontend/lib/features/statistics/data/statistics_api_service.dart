import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/dio_client/dio_client_provider.dart';
import 'package:swaransh_academy/features/statistics/domain/statistics_report.dart';

class StatisticsApiService {
  const StatisticsApiService(this._dio);

  final Dio _dio;

  Future<CoursesReport> getCoursesReport(String month) async =>
      CoursesReport.fromJson(await _getReport('/admin/reports/courses', month));

  Future<PostsReport> getPostsReport(String month) async =>
      PostsReport.fromJson(await _getReport('/admin/reports/posts', month));

  Future<AdmissionsReport> getAdmissionsReport(String month) async =>
      AdmissionsReport.fromJson(
        await _getReport('/admin/reports/admissions', month),
      );

  Future<FeesOverview> getFeesOverview(String month) async =>
      FeesOverview.fromJson(
        await _getReport('/admin/reports/fees/overview', month),
      );

  Future<FeesReport> getFeesReport(String month) async =>
      FeesReport.fromJson(await _getReport('/admin/reports/fees', month));

  Future<Map<String, dynamic>> _getReport(String path, String month) async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: {'month': month},
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('The report API returned an empty response.');
    }
    return data;
  }
}

final statisticsApiServiceProvider = Provider<StatisticsApiService>(
  (ref) => StatisticsApiService(ref.watch(dioProvider)),
);
