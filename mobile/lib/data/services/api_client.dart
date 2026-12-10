import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../core/config/app_config.dart';
import 'secure_token_storage.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required SecureTokenStorage tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
  })  : _tokenStorage = tokenStorage,
        _http = httpClient ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final SecureTokenStorage _tokenStorage;
  final http.Client _http;
  String _baseUrl;

  String get baseUrl => _baseUrl;
  void setBaseUrl(String url) {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) {
      _baseUrl = trimmed;
    }
  }

  static const Duration _timeout = Duration(seconds: 20);

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$normalized').replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
      HttpHeaders.contentTypeHeader: 'application/json; charset=UTF-8',
    };
    if (withAuth) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> _run(Future<http.Response> Function() fn) async {
    try {
      return await fn().timeout(_timeout);
    } on TimeoutException {
      throw ApiException(
        408,
        'Connection timed out. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw ApiException(
        0,
        'Unable to connect right now. Please check your internet connection and try again.',
      );
    } on http.ClientException catch (e) {
      throw ApiException(0, 'Network error: ${e.message}');
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final hdrs = await _headers();
    var response =
        await _run(() => _http.get(_uri(path, query), headers: hdrs));
    if (response.statusCode == 401 && await _tryRefresh()) {
      final freshHdrs = await _headers();
      response =
          await _run(() => _http.get(_uri(path, query), headers: freshHdrs));
    }
    return _decodeOrThrow(response);
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    bool withAuth = true,
  }) async {
    final hdrs = await _headers(withAuth: withAuth);
    final encoded = body != null ? jsonEncode(body) : null;
    var response =
        await _run(() => _http.post(_uri(path), headers: hdrs, body: encoded));
    if (withAuth && response.statusCode == 401 && await _tryRefresh()) {
      final freshHdrs = await _headers(withAuth: true);
      response = await _run(
          () => _http.post(_uri(path), headers: freshHdrs, body: encoded));
    }
    return _decodeOrThrow(response);
  }

  Future<dynamic> put(String path, {Object? body}) async {
    final hdrs = await _headers();
    final response = await _run(
      () => _http.put(_uri(path),
          headers: hdrs, body: body != null ? jsonEncode(body) : null),
    );
    return _decodeOrThrow(response);
  }

  Future<dynamic> patch(String path, {Object? body}) async {
    final hdrs = await _headers();
    final response = await _run(
      () => _http.patch(_uri(path),
          headers: hdrs, body: body != null ? jsonEncode(body) : null),
    );
    return _decodeOrThrow(response);
  }

  Future<dynamic> delete(String path) async {
    final hdrs = await _headers();
    final response = await _run(() => _http.delete(_uri(path), headers: hdrs));
    return _decodeOrThrow(response);
  }

  Future<dynamic> postForm(
    String path, {
    Map<String, String> fields = const {},
  }) async {
    final request = http.MultipartRequest('POST', _uri(path));
    final token = await _tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      request.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
    }
    request.fields.addAll(fields);
    try {
      final streamed =
          await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      return _decodeOrThrow(response);
    } on TimeoutException {
      throw ApiException(408, 'Request timed out. Check your connection.');
    } on SocketException {
      throw ApiException(0, 'Unable to reach server right now.');
    }
  }

  MediaType _mediaTypeForPath(String filePath) {
    final ext = filePath.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      'pdf' => MediaType('application', 'pdf'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  Future<dynamic> uploadMultipart(
    String path, {
    required String fileField,
    required String filePath,
    List<String> extraFilePaths = const [],
    String extraField = 'extra_images',
    Map<String, String> fields = const {},
  }) async {
    final request = http.MultipartRequest('POST', _uri(path));
    final token = await _tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      request.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
    }
    request.fields.addAll(fields);
    request.files.add(
      await http.MultipartFile.fromPath(
        fileField,
        filePath,
        contentType: _mediaTypeForPath(filePath),
      ),
    );
    for (final extra in extraFilePaths) {
      request.files.add(
        await http.MultipartFile.fromPath(
          extraField,
          extra,
          contentType: _mediaTypeForPath(extra),
        ),
      );
    }
    try {
      final streamed =
          await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      return _decodeOrThrow(response);
    } on TimeoutException {
      throw ApiException(408, 'Upload timed out. Check your connection.');
    } on SocketException {
      throw ApiException(0, 'Cannot reach server for upload.');
    }
  }

  Future<bool> _tryRefresh() async {
    final refresh = await _tokenStorage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final hdrs = await _headers(withAuth: false);
      final resp = await _http
          .post(_uri('/auth/refresh'),
              headers: hdrs, body: jsonEncode({'refresh_token': refresh}))
          .timeout(_timeout);
      if (resp.statusCode != 200) return false;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final existingUser = await _tokenStorage.getUserJson() ?? '{}';
      await _tokenStorage.saveSession(
        accessToken: data['access_token'] as String,
        refreshToken: (data['refresh_token'] as String?) ?? refresh,
        userJson: existingUser,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  dynamic _decodeOrThrow(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      final contentType = response.headers['content-type'] ?? '';
      if (contentType.contains('text/csv') ||
          contentType.contains('text/plain')) {
        return response.body;
      }
      return jsonDecode(response.body);
    }
    String message = 'Request failed (${response.statusCode})';
    try {
      final parsed = jsonDecode(response.body);
      if (parsed is Map && parsed['detail'] != null) {
        message = parsed['detail'].toString();
      }
    } catch (_) {}
    throw ApiException(response.statusCode, message);
  }
}
