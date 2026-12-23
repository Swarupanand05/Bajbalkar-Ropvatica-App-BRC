import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../services/local_storage.dart';

class ApiClient {
  late final Dio dio;
  final LocalStorage storage;

  ApiClient(this.storage) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Accept-Encoding': 'gzip, deflate',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = storage.accessToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          // Token expired (401) handling
          if (error.response?.statusCode == 401 && storage.refreshToken != null) {
            try {
              final refreshResponse = await Dio().post(
                ApiEndpoints.refreshToken,
                data: {
                  'refreshToken': storage.refreshToken,
                  'deviceId': 'mobile_device',
                },
              );

              if (refreshResponse.statusCode == 200) {
                final newAccess = refreshResponse.data['accessToken'];
                final newRefresh = refreshResponse.data['refreshToken'] ?? storage.refreshToken;
                final uid = storage.userId ?? '';

                await storage.saveAuth(
                  accessToken: newAccess,
                  refreshToken: newRefresh,
                  userId: uid,
                );

                // Retry original failed request with new token
                final opts = error.requestOptions;
                opts.headers['Authorization'] = 'Bearer $newAccess';
                final cloneReq = await dio.request(
                  opts.path,
                  options: Options(method: opts.method, headers: opts.headers),
                  data: opts.data,
                  queryParameters: opts.queryParameters,
                );
                return handler.resolve(cloneReq);
              }
            } catch (_) {
              await storage.clearAuth();
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) =>
      dio.get(path, queryParameters: queryParameters);

  Future<Response> post(String path, {dynamic data}) =>
      dio.post(path, data: data);

  Future<Response> put(String path, {dynamic data}) =>
      dio.put(path, data: data);

  Future<Response> patch(String path, {dynamic data}) =>
      dio.patch(path, data: data);

  Future<Response> delete(String path, {dynamic data}) =>
      dio.delete(path, data: data);
}
