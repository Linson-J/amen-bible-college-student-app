import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'env.dart';
import 'strings.dart';

const appVersion = '1.0.0';

class ApiError implements Exception {
  final int? status;
  final String code;
  final String message;
  final Map<String, List<String>> errors;
  final int? retryAfter;
  ApiError({this.status, required this.code, required this.message, this.errors = const {}, this.retryAfter});

  String? field(String name) => errors[name]?.firstOrNull;

  String get friendly {
    switch (code) {
      case 'unauthenticated':
        return tr('err_unauth');
      case 'invalid_credentials':
        return tr('err_credentials');
      case 'account_inactive':
        return tr('err_inactive');
      case 'not_found':
        return tr('err_not_found');
      case 'too_many_requests':
        return tr('err_too_many');
      case 'server_error':
      case 'network':
        return tr('err_network');
      default:
        return message.isEmpty ? tr('err_generic') : message;
    }
  }

  @override
  String toString() => friendly;
}

class Session {
  final String token;
  final String? expiresAt;
  Session(this.token, this.expiresAt);
}

/// Token lives only in Keychain / Keystore.
class SessionStore {
  static const _s = FlutterSecureStorage();
  Future<Session?> read() async {
    final t = await _s.read(key: 'token');
    if (t == null) return null;
    final exp = await _s.read(key: 'expires_at');
    final d = exp == null ? null : DateTime.tryParse(exp);
    if (d != null && d.isBefore(DateTime.now())) {
      await clear();
      return null;
    }
    return Session(t, exp);
  }

  Future<void> save(String token, String? expiresAt) async {
    await _s.write(key: 'token', value: token);
    if (expiresAt != null) await _s.write(key: 'expires_at', value: expiresAt);
  }

  Future<void> clear() => _s.deleteAll();
}

class ApiClient {
  final Dio dio;
  String? token;
  VoidCallback? onUnauthorized;
  VoidCallback? onPasswordChangeRequired;
  VoidCallback? onInactive;

  ApiClient()
      : dio = Dio(BaseOptions(
          baseUrl: Env.studentApi,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
          headers: {
            'Accept': 'application/json',
            'X-App': 'student',
            'X-App-Version': appVersion,
            if (Env.apiKey.isNotEmpty) 'X-API-Key': Env.apiKey,
          },
        )) {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
      if (token != null && !o.path.contains('/auth/login')) o.headers['Authorization'] = 'Bearer $token';
      h.next(o);
    }));
  }

  ApiError _map(DioException e) {
    final r = e.response;
    if (r == null) return ApiError(code: 'network', message: 'No connection');
    final body = r.data;
    final status = r.statusCode ?? 0;
    var code = status >= 500 ? 'server_error' : 'error';
    var msg = '';
    final errs = <String, List<String>>{};
    if (body is Map) {
      code = '${body['code'] ?? code}';
      msg = '${body['message'] ?? ''}';
      final eb = body['errors'];
      if (eb is Map) {
        eb.forEach((k, v) => errs['$k'] = (v is List ? v : [v]).map((x) => '$x').toList());
      }
    }
    if (status == 401 && !e.requestOptions.path.contains('/auth/login')) code = 'unauthenticated';
    if (status == 401 && e.requestOptions.path.contains('/auth/login')) code = 'invalid_credentials';
    if (status == 429) code = 'too_many_requests';
    final ra = int.tryParse(r.headers.value('retry-after') ?? '');
    return ApiError(status: status, code: code, message: msg, errors: errs, retryAfter: ra);
  }

  Future<dynamic> _send(Future<Response> Function() call, {bool retry = false}) async {
    try {
      return (await call()).data;
    } on DioException catch (e) {
      if (retry && e.response == null && e.type != DioExceptionType.cancel) {
        try {
          return (await call()).data;
        } on DioException catch (e2) {
          throw _map(e2);
        }
      }
      final err = _map(e);
      if (err.code == 'unauthenticated') onUnauthorized?.call();
      if (err.code == 'password_change_required') onPasswordChangeRequired?.call();
      if (err.code == 'account_inactive' && !e.requestOptions.path.contains('/auth/login')) onInactive?.call();
      throw err;
    }
  }

  /// Only GETs are retried (once).
  Future<dynamic> get(String p, {Map<String, dynamic>? q}) => _send(() => dio.get(p, queryParameters: q), retry: true);
  Future<dynamic> post(String p, [Object? d]) => _send(() => dio.post(p, data: d));
  Future<dynamic> put(String p, [Object? d]) => _send(() => dio.put(p, data: d));
  Future<dynamic> delete(String p) => _send(() => dio.delete(p));

  /// Multipart upload with a long timeout, progress and cancel (used for payments).
  Future<dynamic> upload(String p, FormData form,
      {String? idempotencyKey, void Function(int, int)? onProgress, CancelToken? cancel}) {
    return _send(() => dio.post(p,
        data: form,
        cancelToken: cancel,
        onSendProgress: onProgress,
        options: Options(
          sendTimeout: const Duration(seconds: 120),
          receiveTimeout: const Duration(seconds: 120),
          headers: {'Idempotency-Key': ?idempotencyKey},
          // 200 is the idempotent replay answer: also a success
          validateStatus: (s) => s != null && s >= 200 && s < 300,
        )));
  }
}
