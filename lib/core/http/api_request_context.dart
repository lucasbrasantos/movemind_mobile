/// Safe request metadata. Never contains a query, request body or credentials.
class ApiRequestContext {
  const ApiRequestContext({
    required this.id,
    required this.method,
    required this.route,
    required this.elapsedMilliseconds,
    this.server,
  });
  final String id, method, route;
  final String? server;
  final int elapsedMilliseconds;
}
