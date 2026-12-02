import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sevanest_worker_app/core/config/app_config.dart';
import 'package:sevanest_worker_app/core/errors/failures.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';

class ApiClient {
  ApiClient({required this.tokenStorage, http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  final TokenStorage tokenStorage;
  final http.Client _httpClient;

  Future<bool>? _refreshFuture;

  Uri _buildUri(String path, [Map<String, dynamic>? queryParams]) {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final parsedPathUri = Uri.parse(path.startsWith('/') ? path : '/$path');
    final combinedQueryParams = <String, dynamic>{
      ...parsedPathUri.queryParameters,
      ...?queryParams,
    };
    final rawPath = '${base.path}/${parsedPathUri.path}'.replaceAll(
      RegExp(r'/+'),
      '/',
    );
    return base.replace(
      path: rawPath,
      queryParameters: combinedQueryParams.isNotEmpty
          ? combinedQueryParams.map((k, v) => MapEntry(k, v.toString()))
          : null,
    );
  }

  Future<Map<String, String>> _headers({bool requiresAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (requiresAuth) {
      final token = await tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    bool requiresAuth = true,
  }) async {
    return _sendWithRetry(
      () async {
        final uri = _buildUri(path, queryParams);
        final headers = await _headers(requiresAuth: requiresAuth);
        return _httpClient
            .get(uri, headers: headers)
            .timeout(AppConfig.connectTimeout);
      },
      method: 'GET',
      path: path,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> post(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    return _sendWithRetry(
      () async {
        final uri = _buildUri(path);
        final headers = await _headers(requiresAuth: requiresAuth);
        final encodedBody = body != null ? jsonEncode(body) : null;
        return _httpClient
            .post(uri, headers: headers, body: encodedBody)
            .timeout(AppConfig.connectTimeout);
      },
      method: 'POST',
      path: path,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> patch(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    return _sendWithRetry(
      () async {
        final uri = _buildUri(path);
        final headers = await _headers(requiresAuth: requiresAuth);
        final encodedBody = body != null ? jsonEncode(body) : null;
        return _httpClient
            .patch(uri, headers: headers, body: encodedBody)
            .timeout(AppConfig.connectTimeout);
      },
      method: 'PATCH',
      path: path,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> put(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    return _sendWithRetry(
      () async {
        final uri = _buildUri(path);
        final headers = await _headers(requiresAuth: requiresAuth);
        final encodedBody = body != null ? jsonEncode(body) : null;
        return _httpClient
            .put(uri, headers: headers, body: encodedBody)
            .timeout(AppConfig.connectTimeout);
      },
      method: 'PUT',
      path: path,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> delete(
    String path, {
    dynamic body,
    bool requiresAuth = true,
  }) async {
    return _sendWithRetry(
      () async {
        final uri = _buildUri(path);
        final headers = await _headers(requiresAuth: requiresAuth);
        final encodedBody = body != null ? jsonEncode(body) : null;
        return _httpClient
            .delete(uri, headers: headers, body: encodedBody)
            .timeout(AppConfig.connectTimeout);
      },
      method: 'DELETE',
      path: path,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> uploadFileToSignedUrl({
    required String signedUrl,
    required String httpMethod,
    required List<int> fileBytes,
    required String contentType,
  }) async {
    try {
      debugPrint('[ONBOARDING] Request: $httpMethod <signed-upload-url>');
      final uri = Uri.parse(signedUrl);
      final req = http.Request(httpMethod.toUpperCase(), uri);
      req.headers['Content-Type'] = contentType;
      req.bodyBytes = fileBytes;
      final streamedResponse = await _httpClient
          .send(req)
          .timeout(AppConfig.uploadTimeout);
      final response = await http.Response.fromStream(
        streamedResponse,
      ).timeout(AppConfig.uploadTimeout);
      debugPrint(
        '[ONBOARDING] Response status: ${response.statusCode} for signed upload',
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }
      throw ServerFailure(
        message: 'Upload failed with status ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on TimeoutException catch (e) {
      debugPrint('[ONBOARDING] Timeout on signed upload: $e');
      throw const NetworkFailure(
        message: 'Upload timed out. Please check your connection and retry.',
        code: 'TIMEOUT_ERROR',
      );
    } on SocketException catch (e) {
      debugPrint('[ONBOARDING] Network error on signed upload: $e');
      throw const NetworkFailure();
    } on http.ClientException catch (e) {
      debugPrint('[ONBOARDING] Client exception on signed upload: $e');
      throw const NetworkFailure();
    }
  }

  String _sanitizeBody(String body) {
    if (body.isEmpty) return '<empty>';
    try {
      final parsed = jsonDecode(body);
      if (parsed is Map<String, dynamic>) {
        final copy = Map<String, dynamic>.from(parsed);
        for (final key in [
          'accessToken',
          'refreshToken',
          'token',
          'password',
          'otp',
          'secret',
        ]) {
          if (copy.containsKey(key)) {
            copy[key] = '***REDACTED***';
          }
        }
        return jsonEncode(copy);
      }
    } catch (_) {}
    return body.length > 500 ? '${body.substring(0, 500)}...[truncated]' : body;
  }

  Future<dynamic> _sendWithRetry(
    Future<http.Response> Function() requestFn, {
    required String method,
    required String path,
    required bool requiresAuth,
  }) async {
    debugPrint('[ONBOARDING] Request: $method $path');
    try {
      http.Response response = await requestFn();
      // Handle transient server busy or rate-limiting responses (BUG-42)
      int retryCount = 0;
      while ((response.statusCode == 429 ||
              response.statusCode == 503 ||
              response.statusCode == 502 ||
              response.statusCode == 504) &&
          retryCount < 2) {
        retryCount++;
        final delayMs = 600 * retryCount;
        debugPrint(
          '[ONBOARDING] Server returned ${response.statusCode} for $method $path. Retrying in ${delayMs}ms (attempt $retryCount)...',
        );
        await Future.delayed(Duration(milliseconds: delayMs));
        response = await requestFn();
      }

      debugPrint(
        '[ONBOARDING] Response status: ${response.statusCode} for $method $path',
      );
      if (response.statusCode >= 400) {
        final sanitized = _sanitizeBody(response.body);
        debugPrint('[ONBOARDING] Response error body: $sanitized');
      }
      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _attemptTokenRefresh();
        if (refreshed) {
          debugPrint('[ONBOARDING] Retrying $method $path after token refresh');
          final retriedResponse = await requestFn();
          debugPrint(
            '[ONBOARDING] Response status: ${retriedResponse.statusCode} for retried $method $path',
          );
          return _handleResponse(retriedResponse);
        } else {
          await tokenStorage.clearTokens();
          debugPrint(
            '[ONBOARDING] Request failed: Unauthorized session expired',
          );
          throw const UnauthorizedFailure();
        }
      }
      return _handleResponse(response);
    } on TimeoutException catch (e) {
      debugPrint('[ONBOARDING] Request timed out on $method $path: $e');
      throw const NetworkFailure(
        message: 'Request timed out. Please check your connection and try again.',
        code: 'TIMEOUT_ERROR',
      );
    } on SocketException catch (e) {
      debugPrint('[ONBOARDING] Network error on $method $path: $e');
      throw const NetworkFailure();
    } on http.ClientException catch (e) {
      debugPrint('[ONBOARDING] Client exception on $method $path: $e');
      throw const NetworkFailure();
    }
  }

  Future<bool> _attemptTokenRefresh() {
    final activeRefresh = _refreshFuture;
    if (activeRefresh != null) {
      debugPrint('[ONBOARDING] Joining in-flight token refresh');
      return activeRefresh;
    }

    final future = _performTokenRefresh();
    _refreshFuture = future;
    return future.whenComplete(() {
      if (identical(_refreshFuture, future)) {
        _refreshFuture = null;
      }
    });
  }

  Future<bool> _performTokenRefresh() async {
    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final refreshUri = _buildUri('/api/v1/auth/token/refresh');
      final resp = await _httpClient
          .post(
            refreshUri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(AppConfig.connectTimeout);

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final newAccessToken = data['accessToken'] as String?;
        final newRefreshToken = data['refreshToken'] as String?;
        if (newAccessToken != null && newRefreshToken != null) {
          final workerId = await tokenStorage.getWorkerId();
          await tokenStorage.saveSession(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
            workerId: workerId,
          );
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  dynamic _handleResponse(http.Response response) {
    final status = response.statusCode;
    if (status == 204) {
      return null;
    }

    dynamic bodyJson;
    try {
      if (response.body.isNotEmpty) {
        bodyJson = jsonDecode(response.body);
      }
    } catch (_) {
      bodyJson = response.body;
    }

    if (status >= 200 && status < 300) {
      return bodyJson;
    }

    String message = 'An error occurred ($status)';
    String? code;
    final Map<String, String> fieldErrors = {};

    if (bodyJson is Map<String, dynamic>) {
      if (bodyJson['message'] != null) {
        if (bodyJson['message'] is List) {
          final list = (bodyJson['message'] as List)
              .map((e) => e.toString())
              .toList();
          message = list.join(', ');
          for (final item in list) {
            final parts = item.split(' ');
            if (parts.isNotEmpty) {
              final possibleField = parts.first.trim();
              if (possibleField.isNotEmpty &&
                  !fieldErrors.containsKey(possibleField)) {
                fieldErrors[possibleField] = item;
              }
            }
          }
        } else {
          message = bodyJson['message'].toString();
        }
      }
      if (bodyJson['code'] != null) {
        code = bodyJson['code'].toString();
      }
      if (bodyJson['errors'] is Map) {
        (bodyJson['errors'] as Map).forEach((k, v) {
          fieldErrors[k.toString()] = v.toString();
        });
      } else if (bodyJson['fieldErrors'] is Map) {
        (bodyJson['fieldErrors'] as Map).forEach((k, v) {
          fieldErrors[k.toString()] = v.toString();
        });
      }
      if (bodyJson['missing'] is List &&
          (bodyJson['missing'] as List).isNotEmpty) {
        final missingList = (bodyJson['missing'] as List).join(', ');
        message = '$message (Missing: $missingList)';
        for (final m in bodyJson['missing'] as List) {
          fieldErrors[m.toString()] = '$m is required';
        }
      } else if (bodyJson['details'] != null) {
        message = '$message: ${bodyJson['details']}';
      }
    }

    if (status == 400 || status == 422) {
      debugPrint(
        '[ONBOARDING] Validation failed ($status): $message (code: $code, fieldErrors: $fieldErrors)',
      );
      throw ValidationFailure(
        message: message,
        code: code,
        statusCode: status,
        fieldErrors: fieldErrors,
      );
    } else if (status == 401) {
      debugPrint('[ONBOARDING] Request failed (401): $message (code: $code)');
      throw UnauthorizedFailure(message: message, code: code);
    } else if (status == 403) {
      debugPrint('[ONBOARDING] Request failed (403): $message (code: $code)');
      throw AccountRestrictedFailure(message: message, code: code);
    } else if (status == 404) {
      debugPrint('[ONBOARDING] Request failed (404): $message (code: $code)');
      throw NotFoundFailure(message: message, code: code);
    } else {
      debugPrint(
        '[ONBOARDING] Request failed ($status): $message (code: $code)',
      );
      throw ServerFailure(message: message, code: code, statusCode: status);
    }
  }
}
