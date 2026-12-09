import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config.dart';
import '../storage/app_cache.dart';
import '../storage/token_store.dart';
import 'api_result.dart';
import 'cached.dart';

/// Single HTTP entry point. Widgets never touch Dio.
///
/// Auth model (see the backend's `src/lib/http/mobile.ts`):
///  * every request carries `X-Client: mobile` and `Authorization: Bearer <access>`;
///  * on 401 the refresh token is exchanged ONCE, however many requests failed
///    together, then the original request is retried a single time.
///
/// The single-flight refresh is not an optimisation. The server rotates refresh
/// tokens and treats a replay as theft, so two parallel refreshes would sign the
/// user out.
class ApiClient {
  ApiClient({required this.tokens, Dio? dio, Dio? refreshDio, this.onSessionExpired, this.cache})
      : _dio = dio ?? Dio(_options()),
        _refreshDio = refreshDio ?? Dio(_options());

  final TokenStore tokens;
  final void Function()? onSessionExpired;
  final Dio _dio;
  final Dio _refreshDio; // separate instance: a failed refresh can never recurse.

  /// Where answers of cached GETs are kept, so screens can open from them.
  final AppCache? cache;

  Future<bool>? _refreshing;
  final _inFlight = <String, Future<Object?>>{};

  static BaseOptions _options() => BaseOptions(
        baseUrl: '${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: const {'X-Client': 'mobile', 'Accept': 'application/json'},
        // We read the envelope ourselves; do not throw on 4xx/5xx.
        validateStatus: (_) => true,
      );

  /* ---------------------------------------------------------------- calls */

  /// With [cached], a successful answer is kept on the phone (see [peek]), and
  /// identical requests made while one is on its way share its answer.
  Future<ApiResult<T>> get<T>(String path,
      {Map<String, dynamic>? query, required T Function(dynamic data) parse, bool cached = false}) {
    final store = cache;
    if (!cached || store == null) return _send('GET', path, query: query, parse: parse);

    final key = cacheKey(path, query);
    final shared = _inFlight[key];
    if (shared is Future<ApiResult<T>>) return shared;

    final generation = store.generation;
    final request = _send<T>('GET', path, query: query, parse: (data) {
      final value = parse(data); // Only an answer that parses is kept.
      if (generation == store.generation) store.put(key, data);
      return value;
    });
    _inFlight[key] = request;
    request.whenComplete(() {
      if (identical(_inFlight[key], request)) _inFlight.remove(key);
    });
    return request;
  }

  /// The last answer a cached [get] with the same [path] and [query] received,
  /// or null if there is none (or it no longer parses).
  Cached<T>? peek<T>(String path, {Map<String, dynamic>? query, required T Function(dynamic data) parse}) {
    final entry = cache?.entry(cacheKey(path, query));
    if (entry == null) return null;
    try {
      return Cached(parse(entry.raw), version: entry.changedAt, fresh: entry.fresh);
    } catch (_) {
      return null;
    }
  }

  /// Updates the kept answer of a cached [get] after a change the server accepted.
  void patchCached(String path, Object? Function(Object? data) change, {Map<String, dynamic>? query}) =>
      cache?.patch(cacheKey(path, query), change);

  static String cacheKey(String path, Map<String, dynamic>? query) {
    final params = [
      for (final e in (query ?? const <String, dynamic>{}).entries)
        if (e.value != null) '${e.key}=${e.value}',
    ]..sort();
    return 'api:$path?${params.join('&')}';
  }

  /// [authRetry] is false for credential endpoints, where a 401 means
  /// "wrong credentials", not "expired access token".
  Future<ApiResult<T>> post<T>(String path,
          {Object? body,
          required T Function(dynamic data) parse,
          Object Function()? bodyBuilder,
          Duration? receiveTimeout,
          bool authRetry = true}) =>
      _send('POST', path,
          body: body,
          bodyBuilder: bodyBuilder,
          parse: parse,
          receiveTimeout: receiveTimeout,
          authRetry: authRetry);

  /// A POST answered with a file (audio) rather than the JSON envelope; a
  /// failure still arrives as the envelope.
  Future<ApiResult<Uint8List>> postForBytes(String path, {Object? body, Duration? receiveTimeout}) =>
      _send('POST', path,
          body: body,
          receiveTimeout: receiveTimeout,
          responseType: ResponseType.bytes,
          parse: (d) => d as Uint8List);

  Future<ApiResult<T>> put<T>(String path, {Object? body, required T Function(dynamic data) parse}) =>
      _send('PUT', path, body: body, parse: parse);

  Future<ApiResult<T>> patch<T>(String path, {Object? body, required T Function(dynamic data) parse}) =>
      _send('PATCH', path, body: body, parse: parse);

  Future<ApiResult<T>> delete<T>(String path, {Object? body, required T Function(dynamic data) parse}) =>
      _send('DELETE', path, body: body, parse: parse);

  Future<ApiResult<T>> _send<T>(
    String method,
    String path, {
    Object? body,
    Object Function()? bodyBuilder,
    Map<String, dynamic>? query,
    required T Function(dynamic data) parse,
    Duration? receiveTimeout,
    bool authRetry = true,
    ResponseType? responseType,
  }) async {
    Future<ApiResult<T>> attempt() async {
      try {
        final token = tokens.accessToken;
        final response = await _dio.request<dynamic>(
          path,
          // A multipart FormData can be sent only once; [bodyBuilder] makes a
          // fresh one for the retry that follows a token refresh.
          data: bodyBuilder != null ? bodyBuilder() : body,
          queryParameters: query,
          options: Options(
            method: method,
            receiveTimeout: receiveTimeout,
            responseType: responseType,
            headers: token == null ? null : {'Authorization': 'Bearer $token'},
          ),
        );
        return responseType == ResponseType.bytes
            ? _parseBytes(response, parse)
            : parseEnvelope(response, parse);
      } on DioException catch (e) {
        return mapDioError<T>(e);
      } catch (e) {
        return Err(ErrorCodes.unknown, e.toString());
      }
    }

    // Right after launch there is a refresh token but no access token yet.
    // Minting one first saves every request a guaranteed 401 round trip.
    // Joins a refresh already on its way; never starts a second one.
    if (authRetry && tokens.accessToken == null) {
      final pending = _refreshing;
      if (pending != null) {
        await pending;
      } else if (await tokens.readRefreshToken() != null && tokens.accessToken == null) {
        await refreshSession();
      }
    }

    final first = await attempt();
    final expired = first is Err<T> && first.code == ErrorCodes.unauthenticated;
    if (authRetry && expired && await refreshSession()) return attempt();
    return first;
  }

  /* ------------------------------------------------------------ envelope */

  static ApiResult<T> _parseBytes<T>(Response<dynamic> response, T Function(dynamic) parse) {
    final data = response.data;
    final bytes = data is List<int> ? Uint8List.fromList(data) : null;
    if (response.statusCode == 200 && bytes != null) return Ok(parse(bytes));
    try {
      response.data = jsonDecode(utf8.decode(bytes!));
    } catch (_) {
      // Not the envelope either: reported as an unexpected response.
    }
    return parseEnvelope(response, parse);
  }

  static ApiResult<T> parseEnvelope<T>(Response<dynamic> response, T Function(dynamic) parse) {
    final body = response.data;
    if (body is Map<String, dynamic>) {
      final requestId = body['requestId'] as String?;
      if (body['success'] == true) {
        try {
          return Ok(parse(body['data']), requestId: requestId);
        } catch (e) {
          return Err(ErrorCodes.unknown, 'Unexpected response shape: $e',
              requestId: requestId, status: response.statusCode);
        }
      }
      final error = body['error'];
      if (error is Map<String, dynamic>) {
        final rawFields = error['fields'];
        return Err(
          (error['code'] as String?) ?? ErrorCodes.unknown,
          (error['message'] as String?) ?? '',
          fields: rawFields is Map ? rawFields.map((k, v) => MapEntry('$k', '$v')) : null,
          requestId: requestId,
          status: response.statusCode,
        );
      }
    }
    return Err(ErrorCodes.unknown, 'Unexpected server response (${response.statusCode}).',
        status: response.statusCode);
  }

  static Err<T> mapDioError<T>(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return Err(ErrorCodes.timeout, 'The request timed out.');
      case DioExceptionType.connectionError:
        return Err(ErrorCodes.network, 'No connection.');
      default:
        return Err(ErrorCodes.unknown, e.message ?? 'Request failed.');
    }
  }

  /* ------------------------------------------------------------- refresh */

  /// Exchanges the refresh token for a new pair. Safe to call concurrently:
  /// all callers share one in-flight request.
  Future<bool> refreshSession() => _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    final refresh = await tokens.readRefreshToken();
    if (refresh == null) return false;
    try {
      final response = await _refreshDio.put<dynamic>(
        '/auth/session',
        data: {'refreshToken': refresh},
        // The server rotates the token as soon as it receives this request. If
        // the phone gives up waiting before the answer arrives (a cold server,
        // a slow link), the new token is lost and the one kept here is already
        // spent: presenting it again later reads as token theft and signs this
        // account out everywhere, the website included. So wait generously.
        options: Options(receiveTimeout: const Duration(seconds: 90)),
      );
      final result = parseEnvelope<Map<String, dynamic>>(response, (d) => d as Map<String, dynamic>);
      switch (result) {
        case Ok<Map<String, dynamic>>(:final data):
          final access = data['accessToken'] as String?;
          final newRefresh = data['refreshToken'] as String?;
          if (access == null || newRefresh == null) return false;
          await tokens.save(accessToken: access, refreshToken: newRefresh);
          return true;
        case Err<Map<String, dynamic>>(:final code):
          // 5xx / rate limits are not a verdict on the session. Only an explicit
          // UNAUTHENTICATED ends it.
          if (code == ErrorCodes.unauthenticated) {
            await tokens.clear();
            onSessionExpired?.call();
          }
          return false;
      }
    } on DioException {
      // Offline: keep the refresh token. Bad signal must not sign anyone out.
      return false;
    } catch (_) {
      // The phone's secure storage failed. Report "not renewed" rather than
      // throwing into every request that is waiting on this refresh.
      return false;
    }
  }
}
