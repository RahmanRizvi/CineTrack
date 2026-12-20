import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../storage/secure_token_storage.dart';

class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.errorCode,
    this.fieldErrors,
    this.isNetworkError = false,
    this.responseData,
  });

  final String message;
  final int? statusCode;
  final String? errorCode;
  final Map<String, List<String>>? fieldErrors;
  final bool isNetworkError;
  final dynamic responseData;

  @override
  String toString() => message;
}

class DioClient {
  DioClient(this._tokenStorage) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final SecureTokenStorage _tokenStorage;
  late final Dio dio;

  static ApiException mapDioError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final isNet = error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.response == null;

      if (isNet) {
        return ApiException(
          'Unable to reach CineTrack server. Working offline.',
          isNetworkError: true,
        );
      }

      final status = error.response?.statusCode;
      final data = error.response?.data;
      String message = 'Request failed ($status).';
      String? errorCode;
      Map<String, List<String>>? fieldErrors;

      if (data is Map<String, dynamic>) {
        if (data['message'] is String) {
          message = data['message'] as String;
        }
        if (data['error_code'] is String) {
          errorCode = data['error_code'] as String;
        }
        if (data['errors'] is Map) {
          fieldErrors = {};
          (data['errors'] as Map).forEach((k, v) {
            if (v is List) {
              fieldErrors![k.toString()] = v.map((e) => e.toString()).toList();
            }
          });
        }
      }

      return ApiException(
        message,
        statusCode: status,
        errorCode: errorCode,
        fieldErrors: fieldErrors,
        responseData: data,
      );
    }

    return ApiException(error.toString());
  }
}
