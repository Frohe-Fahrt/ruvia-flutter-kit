import "dart:async";
import "dart:convert";

import "package:http/http.dart" as http;

/// A GraphQL endpoint answering each operation, by name, with a handler.
class FakeApi {
  final Map<String, FutureOr<http.Response> Function(RecordedRequest)> _handlers = {};
  final List<RecordedRequest> requests = [];

  List<String?> get operations => [for (final request in requests) request.operationName];

  void answer(String operationName, FutureOr<http.Response> Function(RecordedRequest) handler) => _handlers[operationName] = handler;

  Future<http.Response> handle(http.Request request) async {
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    final recorded = RecordedRequest(
      url: request.url.toString(),
      query: body["query"] as String,
      operationName: RegExp(r"(?:query|mutation)\s+(\w+)").firstMatch(body["query"] as String)?.group(1),
      sentOperationName: body["operationName"] as String?,
      variables: (body["variables"] as Map?)?.cast<String, dynamic>() ?? const {},
      authorization: request.headers["Authorization"],
    );
    requests.add(recorded);
    final handler = _handlers[recorded.operationName];
    if (handler == null) throw StateError("No answer for ${recorded.operationName}");
    return handler(recorded);
  }
}

class RecordedRequest {
  final String url;

  /// The document sent.
  final String query;

  /// The operation the document declares.
  final String? operationName;

  /// The operation name sent beside the document.
  final String? sentOperationName;
  final Map<String, dynamic> variables;
  final String? authorization;

  const RecordedRequest({
    required this.url,
    required this.query,
    required this.operationName,
    required this.sentOperationName,
    required this.variables,
    required this.authorization,
  });
}

http.Response jsonResponse(Map<String, dynamic> body) => http.Response(jsonEncode(body), 200, headers: {"content-type": "application/json"});

http.Response dataResponse(Map<String, dynamic> data) => jsonResponse({"data": data});

http.Response errorResponse(String errorCode, {Map<String, dynamic> fields = const {}, String? message}) => jsonResponse({
  "data": null,
  "errors": [
    {
      "message": message ?? "$errorCode happened",
      "extensions": {"errorCode": errorCode, "fields": fields},
    },
  ],
});
