import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swaransh_academy/Core/dio_client/dio_client_provider.dart';
import 'package:swaransh_academy/Core/service/api_exceptions.dart';
import 'package:swaransh_academy/features/posts/domain/post.dart';

class PostsApiService {
  PostsApiService(this._dio);

  final Dio _dio;

  Future<List<Post>> getPosts() async {
    try {
      final response = await _dio.get(
        '/posts',
        queryParameters: const {'limit': 50, 'offset': 0},
      );
      final data = response.data;
      if (data is! List) {
        throw ParsingException('Expected a list response from /posts');
      }
      return data
          .map((item) => Post.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } on DioException catch (error) {
      throw mapDioExceptionToApiException(error);
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ParsingException('Failed to parse posts: $error');
    }
  }

  Future<Post> createPost(PostDraft draft) async {
    try {
      final response = await _dio.post('/posts', data: draft.toJson());
      return Post.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (error) {
      throw mapDioExceptionToApiException(error);
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ParsingException('Failed to parse created post: $error');
    }
  }

  Future<PostLikeSummary> setLike(String postId, {required bool liked}) async {
    try {
      final response = liked
          ? await _dio.post('/posts/$postId/likes')
          : await _dio.delete('/posts/$postId/likes');
      return PostLikeSummary.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw mapDioExceptionToApiException(error);
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ParsingException('Failed to parse post like response: $error');
    }
  }
}

final postsApiServiceProvider = Provider<PostsApiService>((ref) {
  return PostsApiService(ref.watch(dioProvider));
});
