import 'package:dio/dio.dart';
import 'config.dart';

class ApiError implements Exception {
  final String message;
  ApiError(this.message);
  @override
  String toString() => message;
}

class Api {
  static final Dio _d = Dio(BaseOptions(
    baseUrl: kApiUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Accept': 'application/json'},
  ));

  static void setToken(String? t) {
    if (t == null) {
      _d.options.headers.remove('Authorization');
    } else {
      _d.options.headers['Authorization'] = 'Bearer $t';
    }
  }

  static Future<dynamic> get(String p, {Map<String, dynamic>? q}) => _run(() => _d.get(p, queryParameters: q));
  static Future<dynamic> post(String p, [Map<String, dynamic>? b]) => _run(() => _d.post(p, data: b));

  static Future<dynamic> _run(Future<Response> Function() f) async {
    try {
      return (await f()).data;
    } on DioException catch (e) {
      throw ApiError(_msg(e));
    }
  }

  static String _msg(DioException e) {
    final d = e.response?.data;
    if (d is Map) {
      final errs = d['errors'];
      if (errs is Map && errs.isNotEmpty) return '${(errs.values.first as List).first}';
      if (d['message'] != null) return '${d['message']}';
    }
    return 'Connexion impossible au serveur';
  }
}