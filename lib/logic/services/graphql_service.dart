import "dart:async";
import "dart:convert";
import "dart:math";

import "package:graphql/client.dart";
import "package:http/http.dart" as http;
import "package:ruvia_kit/config/ruvia_constants.dart";
import "package:ruvia_kit/logic/exceptions.dart";
import "package:ruvia_kit/logic/models/session.dart";
import "package:ruvia_kit/logic/services/session_store.dart";

/// The one way to the RUVIA API: it sends queries and mutations, keeps the session
/// alive and turns the API's error codes into [RuviaApiError]s.
///
/// With a session, every request carries its access token. Shortly before the token
/// expires, and once after an [UnauthenticatedError], the service exchanges the
/// refresh token for a new pair; one exchange runs at a time. When the API refuses
/// the refresh token, the session ends: [sessionChanges] emits null and the request
/// throws [SessionExpiredError].
///
/// Tabs of one browser share the stored session, and a refresh token works only once.
/// So before it refreshes, and once more when the API refuses its refresh token, the
/// service looks at the stored session: one that another tab refreshed from the same
/// sign-in ([Session.signInId]) it takes over, and a second tab no longer signs the
/// first one out. A session another tab signed in stays stored when this one ends.
///
/// A request sent in a session that ends before its answer comes throws
/// [SessionExpiredError] too, whatever the answer: it belongs to whoever was signed in,
/// not to the next user on the device. Nor does a refresh or a second try of that session
/// reach the next one.
///
/// The refresh is the one request that outlives [requestTimeout]: the API has already
/// replaced the tokens, so its late answer holds the only ones that work. The requests
/// waiting for it give up after [requestTimeout], and it goes on without them.
///
/// It sends to [RuviaConstants.apiBaseUrl], which `startRuviaApp` sets before creating it.
class GraphqlService {
  final SessionStore sessionStore;

  /// How long a request waits for its answer before it counts as unanswered; an answer
  /// that comes later is dropped, except a refresh's.
  final Duration requestTimeout;

  /// How long a refresh waits for its answer before the next one may start.
  final Duration refreshTimeout;

  /// How long before the access token expires it is refreshed.
  final Duration refreshMargin;

  /// The pause before a query that got no answer is sent again.
  final Duration retryDelay;

  /// How long a refused refresh waits for another tab to store the session it
  /// refreshed at the same time, before the session ends.
  final Duration handoverWait;

  final DateTime Function() _now;
  final StreamController<Session?> _sessionChanges = StreamController<Session?>.broadcast();
  late final GraphQLClient _client;
  Session? _session;
  int _sessionsEnded = 0;
  Future<void>? _refreshing;
  Future<void> _lastStorageChange = Future.value();

  static const int _queryRetries = 2;

  static const String _refreshSessionMutation = r"""
    mutation RefreshSession($input: RefreshSessionInput!) {
      refreshSession(input: $input) {
        session { accessToken accessTokenExpiresAt refreshToken expiresAt }
      }
    }
  """;

  GraphqlService({
    this.sessionStore = const SessionStore(),
    http.Client? httpClient,
    this.requestTimeout = const Duration(seconds: 15),
    this.refreshTimeout = const Duration(minutes: 1),
    this.refreshMargin = const Duration(seconds: 30),
    this.retryDelay = const Duration(seconds: 2),
    this.handoverWait = const Duration(seconds: 1),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    final apiBaseUrl = RuviaConstants.apiBaseUrl;
    if (apiBaseUrl == null) throw StateError("Start the app with startRuviaApp, which sets RuviaConstants.apiBaseUrl, before creating the GraphqlService.");

    _client = GraphQLClient(
      link: HttpLink(apiBaseUrl, httpClient: httpClient),
      cache: GraphQLCache(),
      // The kit times requests out itself, in _execute: graphql's own timeout keeps
      // listening, and an answer after it completes a finished future, an error the
      // app's zone catches as uncaught.
      queryRequestTimeout: null,
    );
  }

  /// The current session, or null when nobody is signed in.
  Session? get session => _session;

  /// Emits the new session after a sign-in or a refresh, and null when it ends.
  Stream<Session?> get sessionChanges => _sessionChanges.stream;

  /// Loads the stored session. One that can no longer be refreshed is dropped. One
  /// without a [Session.signInId], as a kit before 0.57.2 stored it, gets one, so that
  /// two such sessions never count as the same sign-in.
  Future<Session?> restoreSession() async {
    final stored = await sessionStore.read();
    if (stored == null || stored.expiresAt.isBefore(_now())) {
      await _deleteStoredSession();
      _session = null;
      return null;
    }

    if (stored.signInId == null) return _restoreAsNewSignIn(stored);

    _session = stored;
    return stored;
  }

  /// Makes [session], fresh from a sign-in, the current one with a [Session.signInId] of
  /// its own, and stores it.
  Future<void> startSession(Session session) => _storeSession(session.copyWith(signInId: _newSignInId()));

  /// Forgets the session here and in storage.
  Future<void> endSession() async {
    _forgetSession();
    await _deleteStoredSession();
    _sessionChanges.add(null);
  }

  /// Sends a query; one that gets no answer is sent again twice.
  Future<QueryResult> performQuery(String query, {Map<String, dynamic> variables = const {}, String? operationName}) {
    return _inSession(() async {
      var retries = 0;

      while (true) {
        try {
          return await _send(query, variables, operationName: operationName, isMutation: false);
        } on NetworkError {
          if (retries == _queryRetries) rethrow;
          retries++;
          await Future<void>.delayed(retryDelay);
        }
      }
    });
  }

  /// Sends a mutation once: sending a code or signing in twice is not harmless.
  Future<QueryResult> performMutation(String mutation, {Map<String, dynamic> variables = const {}, String? operationName}) {
    return _inSession(() => _send(mutation, variables, operationName: operationName, isMutation: true));
  }

  Future<void> close() => _sessionChanges.close();

  // A request without a session carries nobody's data, so only one sent with a session
  // is dropped when that session ends before the answer.
  Future<QueryResult> _inSession(Future<QueryResult> Function() send) async {
    if (_session == null) return send();

    final sessionsEnded = _sessionsEnded;
    try {
      final result = await send();
      _throwIfEnded(sessionsEnded);
      return result;
    } on RuviaApiError {
      _throwIfEnded(sessionsEnded);
      rethrow;
    }
  }

  void _throwIfEnded(int sessionsEnded) {
    if (sessionsEnded != _sessionsEnded) throw const SessionExpiredError("The session ended before the answer came.");
  }

  Future<QueryResult> _send(String document, Map<String, dynamic> variables, {required String? operationName, required bool isMutation}) async {
    await _refreshIfExpiring();
    final accessToken = _session?.accessToken;
    final sessionsEnded = _sessionsEnded;

    try {
      return await _execute(document, variables, operationName: operationName, isMutation: isMutation, accessToken: accessToken, timeout: requestTimeout);
    } on UnauthenticatedError {
      if (accessToken == null) rethrow;
      // Sent again under the next user's session, the request would act in their account.
      _throwIfEnded(sessionsEnded);
      // Another request may have refreshed the session meanwhile; refresh only when
      // the refused token is still the current one.
      if (_session?.accessToken == accessToken) await _refresh();
      return _execute(document, variables, operationName: operationName, isMutation: isMutation, accessToken: _session?.accessToken, timeout: requestTimeout);
    }
  }

  Future<void> _refreshIfExpiring() async {
    final session = _session;
    if (session == null || session.accessTokenExpiresAt.isAfter(_now().add(refreshMargin))) return;
    await _refresh();
  }

  // A second refresh with the same refresh token would be refused, and end the session,
  // while the answer to the first is still under way. So the first goes on when the
  // requests waiting for it time out, and later requests wait for it too.
  Future<void> _refresh() => (_refreshing ??= _startRefresh()).timeout(requestTimeout, onTimeout: () => throw _noAnswerWithin(requestTimeout));

  Future<void> _startRefresh() {
    late final Future<void> refresh;
    return refresh = _refreshSession().timeout(refreshTimeout, onTimeout: () => throw _noAnswerWithin(refreshTimeout)).whenComplete(() {
      // The next session may be refreshing by now.
      if (identical(_refreshing, refresh)) _refreshing = null;
    });
  }

  Future<void> _refreshSession() async {
    var session = _session;
    if (session == null) throw const SessionExpiredError("There is no session to refresh.");

    final sessionsEnded = _sessionsEnded;
    final refreshed = await _refreshedInAnotherTab(session);
    _throwIfEnded(sessionsEnded);
    if (refreshed != null) {
      _takeOver(refreshed);
      if (refreshed.accessTokenExpiresAt.isAfter(_now().add(refreshMargin))) return;
      // Taken over late, as after a sleep: its refresh token is the one that works.
      session = refreshed;
    }

    try {
      final result = await _execute(
        _refreshSessionMutation,
        {
          "input": {"refreshToken": session.refreshToken},
        },
        operationName: "RefreshSession",
        isMutation: true,
        accessToken: null,
        timeout: null,
      );
      // The tokens of a session that ended meanwhile would sign its user in again.
      _throwIfEnded(sessionsEnded);
      await _storeSession(Session.fromMap(result.data!["refreshSession"]["session"]).copyWith(signInId: session.signInId));
      // Ended while it was stored: the requests waiting must not go out in the next one.
      _throwIfEnded(sessionsEnded);
    } on InvalidRefreshTokenError {
      // A session that ended meanwhile is not the one to end: it may be the next user's.
      _throwIfEnded(sessionsEnded);
      final refreshed = await _refreshedInAnotherTab(session, wait: handoverWait);
      _throwIfEnded(sessionsEnded);
      if (refreshed != null) {
        _takeOver(refreshed);
        return;
      }

      await _endRefusedSession(session);
      throw const SessionExpiredError("The session has ended; sign in again.");
    }
  }

  /// A failed write does not stop the restore: only the handover between tabs needs the
  /// stored id.
  Future<Session> _restoreAsNewSignIn(Session stored) async {
    final session = stored.copyWith(signInId: _newSignInId());
    _session = session;
    try {
      await _writeSession(session);
    } catch (_) {}
    return session;
  }

  Future<void> _storeSession(Session session) async {
    final sessionsEnded = _sessionsEnded;
    _session = session;
    await _writeSession(session);
    // A session that ended while it was written is nobody's news.
    if (sessionsEnded == _sessionsEnded) _sessionChanges.add(session);
  }

  Future<void> _writeSession(Session session) => _changeStorage(() => sessionStore.write(session));

  Future<void> _deleteStoredSession() => _changeStorage(sessionStore.delete);

  // One change after the other: in the browser a write encrypts before it stores, so a
  // delete that overtook it would leave the session of a user who just signed out.
  Future<void> _changeStorage(Future<void> Function() change) {
    final changed = _lastStorageChange.then((_) => change());
    _lastStorageChange = changed.then((_) {}, onError: (_) {});
    return changed;
  }

  void _forgetSession() {
    _session = null;
    _sessionsEnded++;
    // The next session does not wait for a refresh of this one.
    _refreshing = null;
  }

  // Already stored by the tab that refreshed it, so only made the current one here.
  void _takeOver(Session session) {
    _session = session;
    _sessionChanges.add(session);
  }

  /// The stored session, when another tab refreshed it from [session]'s sign-in. With
  /// [wait], looks once more after it: a tab that refreshed at the same time may still
  /// be storing its session.
  Future<Session?> _refreshedInAnotherTab(Session session, {Duration? wait}) async {
    var stored = await _readStoredSession();
    if (wait != null && !_refreshedFrom(stored, session)) {
      await Future<void>.delayed(wait);
      stored = await _readStoredSession();
    }
    return _refreshedFrom(stored, session) ? stored : null;
  }

  bool _refreshedFrom(Session? stored, Session session) {
    return stored != null && stored.signInId == session.signInId && stored.refreshToken != session.refreshToken;
  }

  // A session another tab signed in meanwhile is that tab's, and stays stored.
  Future<void> _endRefusedSession(Session refused) async {
    final stored = await _readStoredSession();
    if (stored == null || stored.signInId == refused.signInId) return endSession();

    _forgetSession();
    _sessionChanges.add(null);
  }

  // Taking over is a help, not a must: storage that cannot be read hands over nothing,
  // and the refresh goes on as it did before tabs shared it.
  Future<Session?> _readStoredSession() async {
    try {
      return await sessionStore.read();
    } catch (_) {
      return null;
    }
  }

  static String _newSignInId() {
    final random = Random.secure();
    return base64Url.encode([for (var i = 0; i < 16; i++) random.nextInt(256)]);
  }

  Future<QueryResult> _execute(
    String document,
    Map<String, dynamic> variables, {
    required String? operationName,
    required bool isMutation,
    required String? accessToken,
    required Duration? timeout,
  }) async {
    final context = Context.fromList([
      HttpLinkHeaders(headers: {if (accessToken != null) "Authorization": "Bearer $accessToken"}),
    ]);

    final answer = isMutation
        ? _client.mutate(
            MutationOptions(document: gql(document), operationName: operationName, variables: variables, fetchPolicy: FetchPolicy.noCache, context: context),
          )
        : _client.query(
            QueryOptions(document: gql(document), operationName: operationName, variables: variables, fetchPolicy: FetchPolicy.noCache, context: context),
          );
    final result = await (timeout == null ? answer : answer.timeout(timeout, onTimeout: () => throw _noAnswerWithin(timeout)));

    _throwOnError(result);
    return result;
  }

  static NetworkError _noAnswerWithin(Duration timeout) => NetworkError("No answer within ${timeout.inMilliseconds} ms.");

  void _throwOnError(QueryResult result) {
    final exception = result.exception;
    if (exception == null) return;
    if (exception.graphqlErrors.isNotEmpty) throw _apiError(exception.graphqlErrors.first);
    throw NetworkError(exception.linkException?.toString() ?? exception.toString());
  }

  static RuviaApiError _apiError(GraphQLError error) {
    final extensions = error.extensions ?? const <String, dynamic>{};
    final fields = (extensions["fields"] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final message = error.message;

    return switch (extensions["errorCode"]) {
      "InvalidSignInCodeError" => InvalidSignInCodeError(message),
      "InvalidCredentialsError" => InvalidCredentialsError(message),
      "TooManyRequestsError" => TooManyRequestsError(message, retryAfter: (fields["retryAfter"] as num?)?.toInt() ?? 0),
      "InvalidRefreshTokenError" => InvalidRefreshTokenError(message),
      "UnauthenticatedError" => UnauthenticatedError(message),
      "ForbiddenError" => ForbiddenError(message, action: fields["action"]?.toString()),
      "NotFoundError" => NotFoundError(message, resourceType: fields["resourceType"]?.toString(), resourceId: fields["resourceId"]?.toString()),
      "ValidationError" => ValidationError(
        message,
        field: fields["field"]?.toString() ?? "",
        reasons: [for (final reason in (fields["reasons"] as List?) ?? const []) reason.toString()],
      ),
      "EmailDeliveryError" => EmailDeliveryError(message),
      "OutsideAreaError" => OutsideAreaError(message),
      "ServiceUnavailableError" => ServiceUnavailableError(message),
      "NoOfferError" => NoOfferError(message),
      "ProfileIncompleteError" => ProfileIncompleteError(message),
      "BookingNotCancellableError" => BookingNotCancellableError(message),
      "BookingNotChangeableError" => BookingNotChangeableError(message),
      "ShiftNotAssignableError" => ShiftNotAssignableError(message),
      "NoRoomInShiftError" => NoRoomInShiftError(message),
      "NoShiftRunningError" => NoShiftRunningError(message),
      "RideLateError" => RideLateError(message, delayMinutes: (fields["delayMinutes"] as num?)?.toInt() ?? 0),
      "LegalTextsNotAcceptedError" => LegalTextsNotAcceptedError(message),
      "LegalTextOutdatedError" => LegalTextOutdatedError(message),
      final Object? errorCode => UnhandledError(message, errorCode: errorCode?.toString()),
    };
  }
}
