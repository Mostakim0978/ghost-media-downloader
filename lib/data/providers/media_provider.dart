import 'package:dio/dio.dart';
import '../models/media_info.dart';

enum ApiErrorKind {
  invalidUrl,
  unsupportedPlatform,
  timeout,
  networkError,
  rateLimited,
  serverError,
  emptyResponse,
  cancelled,
}

class ApiException implements Exception {
  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => message;
}

class ProviderHealthResult {
  final bool healthy;
  final String endpoint;
  final String message;
  final int latencyMs;

  const ProviderHealthResult({
    required this.healthy,
    required this.endpoint,
    required this.message,
    required this.latencyMs,
  });
}

/// Modular provider contract so GHOST can switch or add media extraction
/// providers later without changing UI or download engine code.
abstract class MediaProvider {
  String get providerName;

  /// Resolves a media URL into real, verified downloadable formats.
  Future<MediaInfo> resolveMedia(
    String inputUrl, {
    CancelToken? cancelToken,
  });

  /// Returns a browser/player-safe media stream URL (proxied on Web for CORS).
  String buildStreamUrl(
    String directMediaUrl, {
    String? fileName,
    bool inline = false,
  });

  /// Returns a CORS-safe thumbnail URL (proxied on Web when needed).
  String? buildThumbnailUrl(String? rawThumbnailUrl);

  /// Verifies connectivity to the active API or proxy endpoint.
  Future<ProviderHealthResult> checkHealth();
}
