import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../models/media_info.dart';
import 'media_provider.dart';

/// Primary provider integrating https://www.noobs-api.pro.bd/m/alldl
/// Supports both direct native calls (Android/iOS) and secure GHOST Backend Proxy
/// routing (default on Web to avoid browser CORS blocks & hide any future keys).
class NoobsAllDlProvider implements MediaProvider {
  final Dio _dio;
  final String directApiBase;
  String proxyBaseUrl;
  bool useProxyOnMobile;

  NoobsAllDlProvider({
    Dio? dio,
    this.directApiBase = AppConstants.defaultDirectApiBase,
    this.proxyBaseUrl = AppConstants.compileTimeProxyUrl,
    this.useProxyOnMobile = false,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: AppConstants.apiTimeout,
                sendTimeout: const Duration(seconds: 15),
                validateStatus: (status) => status != null && status < 600,
              ),
            );

  @override
  String get providerName => _shouldUseProxy
      ? 'GHOST Proxy → Noobs AllDL'
      : 'Noobs AllDL Direct';

  bool get _shouldUseProxy =>
      kIsWeb || (useProxyOnMobile && proxyBaseUrl.trim().isNotEmpty);

  /// Returns normalized proxy origin without trailing slash.
  /// On Web with empty `proxyBaseUrl`, defaults to same-origin (`""`) so
  /// `/api/resolve`, `/api/stream`, and `/api/thumbnail` work automatically
  /// when hosted by `backend/server.js`.
  String get _effectiveProxyOrigin {
    final trimmed = proxyBaseUrl.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  String get activeEndpointDisplay {
    if (_shouldUseProxy) {
      final origin = _effectiveProxyOrigin;
      return origin.isEmpty ? '/api/resolve (Same-Origin Proxy)' : '$origin/api/resolve';
    }
    return directApiBase;
  }

  @override
  Future<MediaInfo> resolveMedia(
    String inputUrl, {
    CancelToken? cancelToken,
  }) async {
    final cleaned = inputUrl.trim();
    if (!GhostFormatters.isValidHttpUrl(cleaned)) {
      throw const ApiException(
        kind: ApiErrorKind.invalidUrl,
        message: 'Please enter a valid http:// or https:// media URL.',
      );
    }

    final encodedUrl = Uri.encodeQueryComponent(cleaned);
    final requestUrl = _shouldUseProxy
        ? '$_effectiveProxyOrigin/api/resolve?url=$encodedUrl'
        : '$directApiBase?url=$encodedUrl';

    try {
      final response = await _dio.get<dynamic>(
        requestUrl,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.json,
          headers: const {'Accept': 'application/json'},
        ),
      );

      final statusCode = response.statusCode ?? 0;
      final dynamic body = response.data;

      if (statusCode == 429) {
        throw const ApiException(
          kind: ApiErrorKind.rateLimited,
          statusCode: 429,
          message: 'Too many requests. Please wait a few seconds and try again.',
        );
      }

      if (body is! Map) {
        throw ApiException(
          kind: ApiErrorKind.serverError,
          statusCode: statusCode,
          message: kIsWeb && statusCode == 404
              ? 'GHOST Backend Proxy not detected at $activeEndpointDisplay. Start the backend server or configure Proxy URL in Settings.'
              : 'Unexpected response from media API (HTTP $statusCode).',
        );
      }

      final map = Map<String, dynamic>.from(body);
      final apiStatus = map['status'];
      final apiError = map['error']?.toString() ?? map['message']?.toString();

      if (apiStatus == false || statusCode >= 400) {
        final msg = (apiError != null && apiError.trim().isNotEmpty)
            ? apiError.trim()
            : 'Media could not be extracted (HTTP $statusCode).';
        final lower = msg.toLowerCase();
        final kind = lower.contains('supported platform')
            ? ApiErrorKind.unsupportedPlatform
            : (statusCode == 429
                ? ApiErrorKind.rateLimited
                : ApiErrorKind.serverError);
        throw ApiException(kind: kind, message: msg, statusCode: statusCode);
      }

      final parsed = MediaInfo.fromApiJson(map, fallbackInputUrl: cleaned);
      if (parsed == null || parsed.formats.isEmpty) {
        throw const ApiException(
          kind: ApiErrorKind.emptyResponse,
          message:
              'The API returned no downloadable media streams for this URL.',
        );
      }
      return parsed;
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const ApiException(
          kind: ApiErrorKind.cancelled,
          message: 'Request cancelled.',
        );
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw const ApiException(
          kind: ApiErrorKind.timeout,
          message:
              'The API took too long to respond. The upstream platform may be slow — please retry.',
        );
      }
      throw ApiException(
        kind: ApiErrorKind.networkError,
        message: kIsWeb
            ? 'Could not connect to GHOST Backend Proxy ($activeEndpointDisplay). Ensure the proxy server is running.'
            : 'Network error while reaching media API. Check your internet connection.',
      );
    } catch (e) {
      throw ApiException(
        kind: ApiErrorKind.serverError,
        message: 'Failed to parse media information: $e',
      );
    }
  }

  @override
  String buildStreamUrl(
    String directMediaUrl, {
    String? fileName,
    bool inline = false,
  }) {
    if (!_shouldUseProxy) {
      return directMediaUrl;
    }
    final encoded = Uri.encodeQueryComponent(directMediaUrl);
    final disp = inline ? 'inline' : 'attachment';
    final nameParam = (fileName != null && fileName.isNotEmpty)
        ? '&filename=${Uri.encodeQueryComponent(fileName)}'
        : '';
    return '$_effectiveProxyOrigin/api/stream?url=$encoded&disposition=$disp$nameParam';
  }

  @override
  String? buildThumbnailUrl(String? rawThumbnailUrl) {
    if (rawThumbnailUrl == null || rawThumbnailUrl.trim().isEmpty) return null;
    if (!_shouldUseProxy) return rawThumbnailUrl;
    return '$_effectiveProxyOrigin/api/thumbnail?url=${Uri.encodeQueryComponent(rawThumbnailUrl.trim())}';
  }

  @override
  Future<ProviderHealthResult> checkHealth() async {
    final stopwatch = Stopwatch()..start();
    final url = _shouldUseProxy
        ? '$_effectiveProxyOrigin/api/health'
        : directApiBase;
    try {
      final response = await _dio.get<dynamic>(
        url,
        options: Options(receiveTimeout: const Duration(seconds: 10)),
      );
      stopwatch.stop();
      final code = response.statusCode ?? 0;
      if (_shouldUseProxy) {
        final ok = code == 200 &&
            response.data is Map &&
            (response.data as Map)['status'] == true;
        return ProviderHealthResult(
          healthy: ok,
          endpoint: activeEndpointDisplay,
          message: ok
              ? 'GHOST Proxy connected & ready (${stopwatch.elapsedMilliseconds} ms)'
              : 'Proxy responded with HTTP $code',
          latencyMs: stopwatch.elapsedMilliseconds,
        );
      }
      // Direct endpoint returns HTTP 400 JSON {"status":false,"error":"Provide a URL (?url=...)"} when reachable
      final ok = code == 200 || (code == 400 && response.data is Map);
      return ProviderHealthResult(
        healthy: ok,
        endpoint: activeEndpointDisplay,
        message: ok
            ? 'Direct API reachable (${stopwatch.elapsedMilliseconds} ms)'
            : 'API responded with HTTP $code',
        latencyMs: stopwatch.elapsedMilliseconds,
      );
    } catch (_) {
      stopwatch.stop();
      return ProviderHealthResult(
        healthy: false,
        endpoint: activeEndpointDisplay,
        message: _shouldUseProxy
            ? 'Cannot reach GHOST Proxy. Start backend/server.js or update Proxy URL.'
            : 'Cannot reach $directApiBase. Check internet connectivity.',
        latencyMs: stopwatch.elapsedMilliseconds,
      );
    }
  }
}
