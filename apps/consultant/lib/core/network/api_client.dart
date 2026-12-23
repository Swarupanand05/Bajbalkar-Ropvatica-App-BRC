import 'dart:async';
import 'package:dio/dio.dart';
import '../services/local_storage.dart';
import '../constants/api_endpoints.dart';

class ConsultantApiClient {
  final Dio _dio;
  final Dio _refreshDio;
  final LocalStorage _storage;
  Future<bool>? _refreshFuture;

  ConsultantApiClient(this._storage, {Dio? dio, Dio? refreshDio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: ConsultantApiEndpoints.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
              headers: {'Content-Type': 'application/json'},
            )),
        _refreshDio = refreshDio ??
            Dio(BaseOptions(
              baseUrl: ConsultantApiEndpoints.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
              headers: {'Content-Type': 'application/json'},
            )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = _storage.accessToken;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) async {
        if (err.response?.statusCode == 401) {
          final refreshed = await tryRefreshToken();
          if (refreshed) {
            final options = err.requestOptions;
            options.headers['Authorization'] = 'Bearer ${_storage.accessToken}';
            final response = await _dio.fetch(options);
            handler.resolve(response);
            return;
          }
          await _storage.clearAuth();
        }
        handler.next(err);
      },
    ));
  }

  Future<bool> tryRefreshToken() {
    _refreshFuture ??= _executeRefresh().whenComplete(() {
      _refreshFuture = null;
    });
    return _refreshFuture!;
  }

  Future<bool> _executeRefresh() async {
    final currentRefresh = _storage.refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) {
      return false;
    }

    try {
      final response = await _refreshDio.post(
        ConsultantApiEndpoints.refreshToken,
        data: {
          'refreshToken': currentRefresh,
          'deviceId': 'consultant_app',
        },
      );
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        final nextAccess = data['accessToken']?.toString();
        final nextRefresh = data['refreshToken']?.toString();
        final nextUserId = data['user']?['id']?.toString() ?? _storage.userId ?? '';
        final nextRole = data['user']?['role']?.toString();

        if (nextAccess != null &&
            nextAccess.isNotEmpty &&
            nextRefresh != null &&
            nextRefresh.isNotEmpty) {
          await _storage.saveAuth(
            accessToken: nextAccess,
            refreshToken: nextRefresh,
            userId: nextUserId,
            role: nextRole,
          );
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<Response> get(String url, {Map<String, dynamic>? queryParameters}) =>
      _dio.get(url, queryParameters: queryParameters);

  Future<Response> post(String url, {dynamic data}) =>
      _dio.post(url, data: data);

  Future<Response> put(String url, {dynamic data}) =>
      _dio.put(url, data: data);

  Future<Response> patch(String url, {dynamic data}) =>
      _dio.patch(url, data: data);

  Future<Response> delete(String url) => _dio.delete(url);
}
