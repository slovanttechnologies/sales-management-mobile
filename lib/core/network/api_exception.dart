class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final List<String> details;

  ApiException(
    this.message, {
    this.statusCode,
    this.details = const [],
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isNetworkError => statusCode == null;

  @override
  String toString() => message;
}
