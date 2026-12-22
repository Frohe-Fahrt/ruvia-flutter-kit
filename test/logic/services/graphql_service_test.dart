import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:flutter/services.dart";
import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/fake_api.dart";

const String _meQuery = "query Me { me { id email name } }";
const String _signOutMutation = "mutation SignOut { signOut { signedOutAt } }";

void main() {
  final now = DateTime.utc(2026, 12, 10, 9);
  late FakeApi api;
  late GraphqlService service;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = FakeApi();
    RuviaConstants.apiBaseUrl = "http://localhost:4000/api/passenger";
    service = GraphqlService(httpClient: MockClient(api.handle), retryDelay: Duration.zero, handoverWait: Duration.zero, now: () => now);
  });

  tearDown(() => service.close());

  group("GraphqlService", () {
    test("says what is missing when the app has not set the API", () {
      RuviaConstants.apiBaseUrl = null;

      expect(() => GraphqlService(), throwsA(isA<StateError>().having((error) => error.message, "message", contains("RuviaConstants.apiBaseUrl"))));
    });

    test("waits 15 s for an answer unless the app says otherwise", () {
      final standard = GraphqlService();
      addTearDown(standard.close);

      expect(standard.requestTimeout, const Duration(seconds: 15));
    });

    test("waits a minute for a refresh unless the app says otherwise", () {
      final standard = GraphqlService();
      addTearDown(standard.close);

      expect(standard.refreshTimeout, const Duration(minutes: 1));
    });
  });

  group("performQuery", () {
    test("sends to the API the app set in RuviaConstants", () async {
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.performQuery(_meQuery);

      expect(api.requests.single.url, "http://localhost:4000/api/passenger");
    });

    test("sends the operation name it is given", () async {
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.performQuery(_meQuery, operationName: "Me");

      expect(api.requests.single.sentOperationName, "Me");
    });

    test("returns the data", () async {
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      final result = await service.performQuery(_meQuery);

      expect(result.data!["me"]["email"], "christian.froh+fahrgast@googlemail.com");
    });

    test("sends no Authorization header without a session", () async {
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.performQuery(_meQuery);

      expect(api.requests.single.authorization, isNull);
    });

    test("sends the access token with a session", () async {
      api.answer("Me", (_) => dataResponse({"me": _me()}));
      await service.startSession(_session(now, accessToken: "access-1"));

      await service.performQuery(_meQuery);

      expect(api.requests.single.authorization, "Bearer access-1");
    });

    test("sends a query that got no answer twice more, then throws NetworkError", () async {
      api.answer("Me", (_) => throw http.ClientException("offline"));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<NetworkError>()));
      expect(api.requests, hasLength(3));
    });

    test("returns the answer of a retry", () async {
      var calls = 0;
      api.answer("Me", (_) => ++calls == 1 ? throw http.ClientException("offline") : dataResponse({"me": _me()}));

      final result = await service.performQuery(_meQuery);

      expect(result.data!["me"]["id"], "u-1");
      expect(api.requests, hasLength(2));
    });

    test("throws NetworkError when the answer is not GraphQL", () async {
      api.answer("Me", (_) => http.Response("<html>Bad gateway</html>", 502));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<NetworkError>()));
    });

    test("does not send an API error again", () async {
      api.answer("Me", (_) => errorResponse("ForbiddenError", fields: {"action": "read"}));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<ForbiddenError>()));
      expect(api.requests, hasLength(1));
    });

    test("waits for an answer as long as the request timeout, past graphql's own default of 5 s", () {
      fakeAsync((async) {
        api.answer("Me", (_) => Future.delayed(const Duration(seconds: 20), () => dataResponse({"me": _me()})));
        final patient = GraphqlService(httpClient: MockClient(api.handle), requestTimeout: const Duration(seconds: 30), now: () => now);
        Map<String, dynamic>? data;

        patient.performQuery(_meQuery).then((answer) => data = answer.data);
        async.elapse(const Duration(seconds: 21));

        expect(data?["me"]["id"], "u-1");
        expect(api.requests, hasLength(1));
        patient.close();
      });
    });

    test("sends a query whose answer takes longer than the request timeout twice more, then throws NetworkError", () async {
      final answer = Completer<http.Response>();
      api.answer("Me", (_) => answer.future);
      final slow = GraphqlService(
        httpClient: MockClient(api.handle),
        requestTimeout: const Duration(milliseconds: 20),
        retryDelay: Duration.zero,
        now: () => now,
      );
      addTearDown(slow.close);

      await expectLater(slow.performQuery(_meQuery), throwsA(isA<NetworkError>()));
      expect(api.requests, hasLength(3));
    });

    test("drops the answers that come after the request timeout without an error", () async {
      final answer = Completer<http.Response>();
      api.answer("Me", (_) => answer.future);
      final slow = GraphqlService(
        httpClient: MockClient(api.handle),
        requestTimeout: const Duration(milliseconds: 20),
        retryDelay: Duration.zero,
        now: () => now,
      );
      addTearDown(slow.close);

      final uncaught = await _uncaughtErrorsOf(() async {
        await expectLater(slow.performQuery(_meQuery), throwsA(isA<NetworkError>()));
        answer.complete(dataResponse({"me": _me()}));
        await pumpEventQueue();
      });

      expect(uncaught, isEmpty);
    });
  });

  group("performMutation", () {
    test("sends a mutation that got no answer only once", () async {
      api.answer("SignOut", (_) => throw http.ClientException("offline"));

      await expectLater(service.performMutation(_signOutMutation), throwsA(isA<NetworkError>()));
      expect(api.requests, hasLength(1));
    });

    test("throws NetworkError once the request timeout has passed without an answer, not before", () {
      fakeAsync((async) {
        api.answer("SignOut", (_) => Completer<http.Response>().future);
        final waiting = GraphqlService(httpClient: MockClient(api.handle), requestTimeout: const Duration(seconds: 10), now: () => now);
        Object? failure;

        waiting.performMutation(_signOutMutation).then<void>((_) {}, onError: (Object error) => failure = error);
        async.elapse(const Duration(milliseconds: 9900));
        expect(failure, isNull);
        async.elapse(const Duration(milliseconds: 200));

        expect(failure, isA<NetworkError>());
        waiting.close();
      });
    });

    test("drops the answer that comes after the request timeout without an error", () async {
      final answer = Completer<http.Response>();
      api.answer("SignOut", (_) => answer.future);
      final slow = GraphqlService(httpClient: MockClient(api.handle), requestTimeout: const Duration(milliseconds: 20), now: () => now);
      addTearDown(slow.close);

      final uncaught = await _uncaughtErrorsOf(() async {
        await expectLater(slow.performMutation(_signOutMutation), throwsA(isA<NetworkError>()));
        answer.complete(dataResponse({"signOut": null}));
        await pumpEventQueue();
      });

      expect(uncaught, isEmpty);
      expect(api.requests, hasLength(1));
    });

    test("sends the operation name it is given", () async {
      api.answer("SignOut", (_) => dataResponse({"signOut": null}));

      await service.performMutation(_signOutMutation, operationName: "SignOut");

      expect(api.requests.single.sentOperationName, "SignOut");
    });

    test("sends the variables", () async {
      api.answer("SignOut", (_) => dataResponse({"signOut": null}));

      await service.performMutation(_signOutMutation, variables: {"a": 1});

      expect(api.requests.single.variables, {"a": 1});
    });
  });

  group("API errors", () {
    test("InvalidSignInCodeError", () async {
      api.answer("Me", (_) => errorResponse("InvalidSignInCodeError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<InvalidSignInCodeError>()));
    });

    test("InvalidCredentialsError", () async {
      api.answer("Me", (_) => errorResponse("InvalidCredentialsError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<InvalidCredentialsError>()));
    });

    test("TooManyRequestsError with the seconds to wait", () async {
      api.answer("Me", (_) => errorResponse("TooManyRequestsError", fields: {"retryAfter": 1740}));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<TooManyRequestsError>().having((error) => error.retryAfter, "retryAfter", 1740)));
    });

    test("ForbiddenError with the action", () async {
      api.answer("Me", (_) => errorResponse("ForbiddenError", fields: {"action": "list_users"}));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<ForbiddenError>().having((error) => error.action, "action", "list_users")));
    });

    test("NotFoundError with the resource", () async {
      api.answer("Me", (_) => errorResponse("NotFoundError", fields: {"resourceType": "OnDemandService", "resourceId": "s-1"}));
      await expectLater(
        service.performQuery(_meQuery),
        throwsA(
          isA<NotFoundError>()
              .having((error) => error.resourceType, "resourceType", "OnDemandService")
              .having((error) => error.resourceId, "resourceId", "s-1"),
        ),
      );
    });

    test("ValidationError with the field and its reasons", () async {
      api.answer(
        "Me",
        (_) => errorResponse(
          "ValidationError",
          fields: {
            "field": "email",
            "reasons": ["has invalid format"],
          },
        ),
      );
      await expectLater(
        service.performQuery(_meQuery),
        throwsA(isA<ValidationError>().having((error) => error.field, "field", "email").having((error) => error.reasons, "reasons", ["has invalid format"])),
      );
    });

    test("EmailDeliveryError", () async {
      api.answer("Me", (_) => errorResponse("EmailDeliveryError", fields: {"reason": "rejected"}));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<EmailDeliveryError>()));
    });

    test("InvalidRefreshTokenError", () async {
      api.answer("Me", (_) => errorResponse("InvalidRefreshTokenError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<InvalidRefreshTokenError>()));
    });

    test("OutsideAreaError with the API's message", () async {
      api.answer("Me", (_) => errorResponse("OutsideAreaError", message: "Hier ist keine Adresse in der Nähe."));
      await expectLater(
        service.performQuery(_meQuery),
        throwsA(isA<OutsideAreaError>().having((error) => error.message, "message", "Hier ist keine Adresse in der Nähe.")),
      );
    });

    test("ServiceUnavailableError", () async {
      api.answer("Me", (_) => errorResponse("ServiceUnavailableError", fields: {"service": "geocoding", "reason": "timeout"}));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<ServiceUnavailableError>()));
    });

    test("NoOfferError with the API's message", () async {
      api.answer("Me", (_) => errorResponse("NoOfferError", message: "Zu dieser Zeit kann kein Fahrzeug die Fahrt übernehmen."));
      await expectLater(
        service.performQuery(_meQuery),
        throwsA(isA<NoOfferError>().having((error) => error.message, "message", "Zu dieser Zeit kann kein Fahrzeug die Fahrt übernehmen.")),
      );
    });

    test("ProfileIncompleteError", () async {
      api.answer("Me", (_) => errorResponse("ProfileIncompleteError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<ProfileIncompleteError>()));
    });

    test("BookingNotCancellableError", () async {
      api.answer("Me", (_) => errorResponse("BookingNotCancellableError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<BookingNotCancellableError>()));
    });

    test("BookingNotChangeableError", () async {
      api.answer("Me", (_) => errorResponse("BookingNotChangeableError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<BookingNotChangeableError>()));
    });

    test("ShiftNotAssignableError", () async {
      api.answer("Me", (_) => errorResponse("ShiftNotAssignableError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<ShiftNotAssignableError>()));
    });

    test("NoRoomInShiftError", () async {
      api.answer("Me", (_) => errorResponse("NoRoomInShiftError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<NoRoomInShiftError>()));
    });

    test("NoShiftRunningError", () async {
      api.answer("Me", (_) => errorResponse("NoShiftRunningError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<NoShiftRunningError>()));
    });

    test("LegalTextsNotAcceptedError", () async {
      api.answer("Me", (_) => errorResponse("LegalTextsNotAcceptedError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<LegalTextsNotAcceptedError>()));
    });

    test("LegalTextOutdatedError", () async {
      api.answer("Me", (_) => errorResponse("LegalTextOutdatedError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<LegalTextOutdatedError>()));
    });

    test("RideLateError carries how many minutes later the ride fits", () async {
      api.answer("Me", (_) => errorResponse("RideLateError", fields: {"delayMinutes": 10}));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<RideLateError>().having((error) => error.delayMinutes, "delayMinutes", 10)));
    });

    test("RideLateError without its minutes counts none", () async {
      api.answer("Me", (_) => errorResponse("RideLateError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<RideLateError>().having((error) => error.delayMinutes, "delayMinutes", 0)));
    });

    test("an unknown code becomes UnhandledError, naming the code", () async {
      api.answer("Me", (_) => errorResponse("BrandNewError"));
      await expectLater(service.performQuery(_meQuery), throwsA(isA<UnhandledError>().having((error) => error.errorCode, "errorCode", "BrandNewError")));
    });

    test("an error without a code becomes UnhandledError", () async {
      api.answer(
        "Me",
        (_) => jsonResponse({
          "errors": [
            {"message": "boom"},
          ],
        }),
      );
      await expectLater(service.performQuery(_meQuery), throwsA(isA<UnhandledError>().having((error) => error.message, "message", "boom")));
    });

    test("UnauthenticatedError without a session is thrown as it is", () async {
      api.answer("Me", (_) => errorResponse("UnauthenticatedError"));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<UnauthenticatedError>()));
      expect(api.operations, ["Me"]);
    });
  });

  group("refresh", () {
    test("exchanges the refresh token before a request when the access token expires within 30 seconds", () async {
      await service.startSession(_session(now, accessToken: "old", refreshToken: "refresh-old", accessTokenValidFor: const Duration(seconds: 29)));
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "new", refreshToken: "refresh-new")}));
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.performQuery(_meQuery);

      expect(api.operations, ["RefreshSession", "Me"]);
      expect(api.requests.first.sentOperationName, "RefreshSession");
      expect(api.requests.first.authorization, isNull);
      expect(api.requests.first.variables, {
        "input": {"refreshToken": "refresh-old"},
      });
      expect(api.requests.last.authorization, "Bearer new");
      expect(service.session!.refreshToken, "refresh-new");
      expect(await const SessionStore().read(), service.session);
    });

    test("keeps an access token that is valid for longer", () async {
      await service.startSession(_session(now, accessToken: "old", accessTokenValidFor: const Duration(seconds: 31)));
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.performQuery(_meQuery);

      expect(api.operations, ["Me"]);
    });

    test("refreshes once after UnauthenticatedError and sends the request again", () async {
      await service.startSession(_session(now, accessToken: "revoked"));
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "new")}));
      api.answer("Me", (request) => request.authorization == "Bearer new" ? dataResponse({"me": _me()}) : errorResponse("UnauthenticatedError"));

      final result = await service.performQuery(_meQuery);

      expect(result.data!["me"]["id"], "u-1");
      expect(api.operations, ["Me", "RefreshSession", "Me"]);
    });

    test("throws UnauthenticatedError when the request is refused after the refresh too", () async {
      await service.startSession(_session(now, accessToken: "revoked"));
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "new")}));
      api.answer("Me", (_) => errorResponse("UnauthenticatedError"));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<UnauthenticatedError>()));
      expect(api.operations, ["Me", "RefreshSession", "Me"]);
    });

    test("ends the session and throws SessionExpiredError when the API refuses the refresh token", () async {
      await service.startSession(_session(now, accessTokenValidFor: Duration.zero));
      final changes = <Session?>[];
      final subscription = service.sessionChanges.listen(changes.add);
      api.answer("RefreshSession", (_) => errorResponse("InvalidRefreshTokenError"));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<SessionExpiredError>()));
      await pumpEventQueue();

      expect(service.session, isNull);
      expect(await const SessionStore().read(), isNull);
      expect(changes, [null]);
      expect(api.operations, ["RefreshSession"]);
      await subscription.cancel();
    });

    test("keeps the session when the refresh got no answer", () async {
      await service.startSession(_session(now, accessTokenValidFor: Duration.zero));
      final session = service.session;
      api.answer("RefreshSession", (_) => throw http.ClientException("offline"));

      await expectLater(service.performMutation(_signOutMutation), throwsA(isA<NetworkError>()));

      expect(session, isNotNull);
      expect(service.session, session);
    });

    test("runs one refresh for requests sent at the same time", () async {
      await service.startSession(_session(now, accessTokenValidFor: Duration.zero));
      final refreshAnswered = Completer<void>();
      api.answer("RefreshSession", (_) async {
        await refreshAnswered.future;
        return dataResponse({"refreshSession": _sessionPayload(now, accessToken: "new")});
      });
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      final requests = [service.performQuery(_meQuery), service.performQuery(_meQuery)];
      await pumpEventQueue();
      refreshAnswered.complete();
      await Future.wait(requests);

      expect(api.operations.where((operation) => operation == "RefreshSession"), hasLength(1));
      expect(api.requests.where((request) => request.operationName == "Me").map((request) => request.authorization), ["Bearer new", "Bearer new"]);
    });
  });

  group("a refresh without an answer within the request timeout", () {
    // With the timeouts an app has; the session's access token has run out.
    GraphqlService startSlow(FakeAsync async) {
      final slow = GraphqlService(httpClient: MockClient(api.handle), now: () => now);
      slow.startSession(_session(now, accessToken: "old", refreshToken: "refresh-old", accessTokenValidFor: Duration.zero));
      async.flushMicrotasks();
      return slow;
    }

    http.Response refreshed() => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "new", refreshToken: "refresh-new")});

    test("keeps the session its late answer brings", () {
      fakeAsync((async) {
        api.answer("RefreshSession", (_) => Future.delayed(const Duration(seconds: 25), refreshed));
        final slow = startSlow(async);
        final changes = <Session?>[];
        slow.sessionChanges.listen(changes.add);
        Object? failure;
        Session? stored;

        slow.performMutation(_signOutMutation).then<void>((_) {}, onError: (Object error) => failure = error);
        async.elapse(const Duration(seconds: 14));
        expect(failure, isNull);
        async.elapse(const Duration(seconds: 2));
        expect(failure, isA<NetworkError>());
        expect(slow.session!.accessToken, "old");
        async.elapse(const Duration(seconds: 10));
        const SessionStore().read().then((session) => stored = session);
        async.flushMicrotasks();

        expect(slow.session!.refreshToken, "refresh-new");
        expect(stored, slow.session);
        expect(changes, [slow.session]);
        expect(api.operations, ["RefreshSession"]);
        slow.close();
      });
    });

    test("is not sent a second time while its answer is under way, and later requests wait for it", () {
      fakeAsync((async) {
        api.answer("RefreshSession", (_) => Future.delayed(const Duration(seconds: 25), refreshed));
        api.answer("Me", (_) => dataResponse({"me": _me()}));
        final slow = startSlow(async);
        final names = <String>[];

        slow.performQuery(_meQuery).then((answer) => names.add("first ${answer.data!["me"]["id"]}"));
        async.elapse(const Duration(seconds: 20));
        slow.performQuery(_meQuery).then((answer) => names.add("second ${answer.data!["me"]["id"]}"));
        async.elapse(const Duration(seconds: 6));

        expect(names, unorderedEquals(["first u-1", "second u-1"]));
        expect(api.operations, ["RefreshSession", "Me", "Me"]);
        expect(api.requests.skip(1).map((request) => request.authorization), ["Bearer new", "Bearer new"]);
        slow.close();
      });
    });

    test("ends the session once its late answer is a refusal, without an error the app cannot catch", () {
      final uncaught = <Object>[];
      runZonedGuarded(() {
        fakeAsync((async) {
          api.answer("RefreshSession", (_) => Future.delayed(const Duration(seconds: 25), () => errorResponse("InvalidRefreshTokenError")));
          final slow = startSlow(async);
          final changes = <Session?>[];
          slow.sessionChanges.listen(changes.add);
          Object? failure;

          slow.performMutation(_signOutMutation).then<void>((_) {}, onError: (Object error) => failure = error);
          async.elapse(const Duration(seconds: 30));

          expect(failure, isA<NetworkError>());
          expect(slow.session, isNull);
          expect(changes, [null]);
          slow.close();
        });
      }, (error, _) => uncaught.add(error));

      expect(uncaught, isEmpty);
    });

    test("gives way to the next one after the refresh timeout", () {
      fakeAsync((async) {
        var refreshes = 0;
        api.answer("RefreshSession", (_) => ++refreshes == 1 ? Completer<http.Response>().future : refreshed());
        api.answer("SignOut", (_) => dataResponse({"signOut": null}));
        final slow = startSlow(async);
        var answers = 0;

        slow.performMutation(_signOutMutation).then<void>((_) {}, onError: (_) {});
        async.elapse(const Duration(seconds: 59));
        expect(refreshes, 1);
        async.elapse(const Duration(seconds: 2));
        slow.performMutation(_signOutMutation).then((_) => answers++);
        async.elapse(const Duration(seconds: 1));

        expect(api.operations, ["RefreshSession", "RefreshSession", "SignOut"]);
        expect(answers, 1);
        expect(slow.session!.accessToken, "new");
        slow.close();
      });
    });

    test("still saves the session when its answer comes while the next one is refused", () {
      fakeAsync((async) {
        var refreshes = 0;
        api.answer(
          "RefreshSession",
          (_) => ++refreshes == 1 ? Future.delayed(const Duration(milliseconds: 61500), refreshed) : errorResponse("InvalidRefreshTokenError"),
        );
        api.answer("SignOut", (_) => dataResponse({"signOut": null}));
        final slow = startSlow(async);

        slow.performMutation(_signOutMutation).then<void>((_) {}, onError: (_) {});
        async.elapse(const Duration(seconds: 61));
        slow.performMutation(_signOutMutation);
        async.elapse(const Duration(seconds: 2));

        expect(slow.session!.accessToken, "new");
        expect(api.operations, ["RefreshSession", "RefreshSession", "SignOut"]);
        expect(api.requests.last.authorization, "Bearer new");
        slow.close();
      });
    });

    test("does not hold up the next session, which refreshes on its own and once", () {
      fakeAsync((async) {
        api.answer("RefreshSession", (request) {
          final ofEnded = request.variables["input"]["refreshToken"] == "refresh-old";
          return Future.delayed(
            Duration(seconds: ofEnded ? 20 : 12),
            () => dataResponse({
              "refreshSession": _sessionPayload(now, accessToken: ofEnded ? "ended" : "next-new", refreshToken: ofEnded ? "refresh-ended" : "refresh-next-new"),
            }),
          );
        });
        api.answer("Me", (_) => dataResponse({"me": _me()}));
        final slow = startSlow(async);
        slow.performMutation(_signOutMutation).then<void>((_) {}, onError: (_) {});
        async.elapse(const Duration(seconds: 10));

        slow.endSession();
        slow.startSession(_session(now, accessToken: "next", refreshToken: "refresh-next", accessTokenValidFor: Duration.zero));
        async.flushMicrotasks();
        slow.performQuery(_meQuery);
        // The ended session's refresh answers at 20 s, the next one's at 22 s.
        async.elapse(const Duration(seconds: 11));
        slow.performQuery(_meQuery);
        async.elapse(const Duration(seconds: 2));

        expect(api.operations, ["RefreshSession", "RefreshSession", "Me", "Me"]);
        expect(api.requests.skip(2).map((request) => request.authorization), ["Bearer next-new", "Bearer next-new"]);
        expect(slow.session!.accessToken, "next-new");
        slow.close();
      });
    });
  });

  group("restoreSession", () {
    test("loads the stored session", () async {
      final session = _session(now, signInId: "sign-in-1");
      await const SessionStore().write(session);

      expect(await service.restoreSession(), session);
      expect(service.session, session);
    });

    test("returns null when nothing is stored", () async {
      expect(await service.restoreSession(), isNull);
    });

    test("drops a stored session that can no longer be refreshed", () async {
      await const SessionStore().write(_session(now, validFor: const Duration(seconds: -1)));

      expect(await service.restoreSession(), isNull);
      expect(service.session, isNull);
      expect(await const SessionStore().read(), isNull);
    });

    test("gives a session stored without a sign-in id, as kits before 0.57.2 stored it, one and stores it", () async {
      await const SessionStore().write(_session(now, refreshToken: "refresh-1"));

      final restored = await service.restoreSession();

      expect(restored!.signInId, isNotNull);
      expect(restored.refreshToken, "refresh-1");
      expect(service.session, restored);
      expect(await const SessionStore().read(), restored);
    });

    test("restores a session without a sign-in id when the one it gets cannot be stored", () async {
      await const SessionStore().write(_session(now, refreshToken: "refresh-1"));
      final tab = GraphqlService(sessionStore: const _UnwritableSessionStore(), httpClient: MockClient(api.handle), now: () => now);
      addTearDown(tab.close);

      final restored = await tab.restoreSession();

      expect(restored!.refreshToken, "refresh-1");
      expect(tab.session, restored);
    });
  });

  group("startSession", () {
    test("stores the session and tells listeners", () async {
      final changes = <Session?>[];
      final subscription = service.sessionChanges.listen(changes.add);

      await service.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1"));
      await pumpEventQueue();

      expect(service.session!.accessToken, "access-1");
      expect(service.session!.refreshToken, "refresh-1");
      expect(await const SessionStore().read(), service.session);
      expect(changes, [service.session]);
      await subscription.cancel();
    });

    test("gives the session a sign-in id, which its refreshes keep", () async {
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-2", refreshToken: "refresh-2")}));
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.startSession(_session(now, accessTokenValidFor: Duration.zero));
      final signInId = service.session!.signInId;
      await service.performQuery(_meQuery);

      expect(signInId, isNotNull);
      expect(service.session!.refreshToken, "refresh-2");
      expect(service.session!.signInId, signInId);
      expect((await const SessionStore().read())!.signInId, signInId);
    });

    test("gives each sign-in a sign-in id of its own", () async {
      await service.startSession(_session(now));
      final first = service.session!.signInId;
      await service.endSession();
      await service.startSession(_session(now));

      expect(service.session!.signInId, isNot(first));
    });
  });

  group("tabs of one browser", () {
    test("take over the session another tab refreshed instead of refreshing it again", () async {
      await service.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: const Duration(seconds: 10)));
      final refreshed = service.session!.copyWith(accessToken: "access-2", refreshToken: "refresh-2", accessTokenExpiresAt: _in15Minutes(now));
      await const SessionStore().write(refreshed);
      final changes = <Session?>[];
      final subscription = service.sessionChanges.listen(changes.add);
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.performQuery(_meQuery);
      await pumpEventQueue();

      expect(api.operations, ["Me"]);
      expect(api.requests.single.authorization, "Bearer access-2");
      expect(service.session, refreshed);
      expect(changes, [refreshed]);
      await subscription.cancel();
    });

    test("take over the session another tab refreshed when the API refuses the access token it replaced", () async {
      await service.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1"));
      await const SessionStore().write(service.session!.copyWith(accessToken: "access-2", refreshToken: "refresh-2"));
      api.answer("Me", (request) => request.authorization == "Bearer access-2" ? dataResponse({"me": _me()}) : errorResponse("UnauthenticatedError"));

      final result = await service.performQuery(_meQuery);

      expect(result.data!["me"]["id"], "u-1");
      expect(api.operations, ["Me", "Me"]);
    });

    test("refresh with the stored refresh token when the session they take over expires too", () async {
      await service.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      final signInId = service.session!.signInId;
      await const SessionStore().write(service.session!.copyWith(accessToken: "access-2", refreshToken: "refresh-2"));
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-3", refreshToken: "refresh-3")}));
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await service.performQuery(_meQuery);

      expect(api.operations, ["RefreshSession", "Me"]);
      expect(api.requests.first.variables, {
        "input": {"refreshToken": "refresh-2"},
      });
      expect(api.requests.last.authorization, "Bearer access-3");
      expect(service.session!.signInId, signInId);
    });

    test("take over at once the session another tab stored while their own refresh was refused", () async {
      final patient = GraphqlService(httpClient: MockClient(api.handle), handoverWait: const Duration(hours: 1), now: () => now);
      addTearDown(patient.close);
      await patient.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      api.answer("RefreshSession", (_) async {
        await const SessionStore().write(patient.session!.copyWith(accessToken: "access-2", refreshToken: "refresh-2"));
        return errorResponse("InvalidRefreshTokenError");
      });
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await patient.performQuery(_meQuery);

      expect(api.operations, ["RefreshSession", "Me"]);
      expect(api.requests.last.authorization, "Bearer access-2");
      expect(patient.session!.refreshToken, "refresh-2");
    });

    test("wait for another tab that is still storing the session it refreshed at the same time", () async {
      final waiting = GraphqlService(httpClient: MockClient(api.handle), handoverWait: const Duration(milliseconds: 500), now: () => now);
      addTearDown(waiting.close);
      await waiting.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      final refreshed = waiting.session!.copyWith(accessToken: "access-2", refreshToken: "refresh-2");
      api.answer("RefreshSession", (_) {
        Timer(const Duration(milliseconds: 20), () => const SessionStore().write(refreshed));
        return errorResponse("InvalidRefreshTokenError");
      });
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await waiting.performQuery(_meQuery);

      expect(api.operations, ["RefreshSession", "Me"]);
      expect(api.requests.last.authorization, "Bearer access-2");
    });

    test("end their own session, but keep stored the one another tab signed in", () async {
      await service.startSession(_session(now, refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      final other = _session(now, accessToken: "access-other", refreshToken: "refresh-other", signInId: "sign-in-2");
      await const SessionStore().write(other);
      final changes = <Session?>[];
      final subscription = service.sessionChanges.listen(changes.add);
      api.answer("RefreshSession", (_) => errorResponse("InvalidRefreshTokenError"));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<SessionExpiredError>()));
      await pumpEventQueue();

      expect(api.operations, ["RefreshSession"]);
      expect(api.requests.single.variables, {
        "input": {"refreshToken": "refresh-1"},
      });
      expect(service.session, isNull);
      expect(changes, [null]);
      expect(await const SessionStore().read(), other);
      await subscription.cancel();
    });

    test("never take over the session of someone who signed in in a tab still on a kit before 0.57.2", () async {
      await const SessionStore().write(_session(now, accessToken: "access-anna", refreshToken: "refresh-anna"));
      await service.restoreSession();
      final ben = _session(now, accessToken: "access-ben", refreshToken: "refresh-ben");
      await const SessionStore().write(ben);
      api.answer("Me", (request) => request.authorization == "Bearer access-ben" ? dataResponse({"me": _me()}) : errorResponse("UnauthenticatedError"));
      api.answer("RefreshSession", (_) => errorResponse("InvalidRefreshTokenError"));

      await expectLater(service.performQuery(_meQuery), throwsA(isA<SessionExpiredError>()));

      expect(api.requests.map((request) => request.authorization), isNot(contains("Bearer access-ben")));
      expect(service.session, isNull);
      expect(await const SessionStore().read(), ben);
    });

    test("that restored a session of a kit before 0.57.2 hand its refreshes over", () async {
      await const SessionStore().write(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      final otherTab = GraphqlService(httpClient: MockClient(api.handle), now: () => now);
      addTearDown(otherTab.close);
      await otherTab.restoreSession();
      await service.restoreSession();
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-2", refreshToken: "refresh-2")}));
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      await otherTab.performQuery(_meQuery);
      await service.performQuery(_meQuery);

      expect(api.operations, ["RefreshSession", "Me", "Me"]);
      expect(api.requests.last.authorization, "Bearer access-2");
      expect(service.session, otherTab.session);
    });

    test("take over nothing once they signed out while they looked at the stored session", () async {
      final store = _HeldSessionStore();
      final tab = GraphqlService(sessionStore: store, httpClient: MockClient(api.handle), now: () => now);
      addTearDown(tab.close);
      await tab.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      await store.write(tab.session!.copyWith(accessToken: "access-2", refreshToken: "refresh-2", accessTokenExpiresAt: _in15Minutes(now)));
      final held = store.held = Completer<void>();
      final query = tab.performQuery(_meQuery);
      await pumpEventQueue();

      await tab.endSession();
      held.complete();

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
      expect(tab.session, isNull);
      expect(api.operations, isEmpty);
    });

    test("keep the next user's session when a refused refresh of the last one ends its wait", () async {
      final store = _HeldSessionStore();
      final tab = GraphqlService(sessionStore: store, httpClient: MockClient(api.handle), handoverWait: Duration.zero, now: () => now);
      addTearDown(tab.close);
      await tab.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      final held = Completer<void>();
      api.answer("RefreshSession", (_) {
        store.held = held;
        return errorResponse("InvalidRefreshTokenError");
      });
      final query = tab.performQuery(_meQuery);
      await pumpEventQueue();

      await tab.endSession();
      await tab.startSession(_session(now, accessToken: "access-next", refreshToken: "refresh-next"));
      held.complete();

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
      expect(tab.session!.accessToken, "access-next");
      expect(await store.read(), tab.session);
    });

    test("refresh their own session when the stored one cannot be read", () async {
      final tab = GraphqlService(sessionStore: const _UnreadableSessionStore(), httpClient: MockClient(api.handle), now: () => now);
      addTearDown(tab.close);
      await tab.startSession(_session(now, accessToken: "access-1", refreshToken: "refresh-1", accessTokenValidFor: Duration.zero));
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-2", refreshToken: "refresh-2")}));
      api.answer("Me", (_) => dataResponse({"me": _me()}));

      final result = await tab.performQuery(_meQuery);

      expect(result.data!["me"]["id"], "u-1");
      expect(api.requests.first.variables, {
        "input": {"refreshToken": "refresh-1"},
      });
      expect(api.requests.last.authorization, "Bearer access-2");
    });
  });

  group("endSession", () {
    test("forgets the session and tells listeners", () async {
      await service.startSession(_session(now));
      final changes = <Session?>[];
      final subscription = service.sessionChanges.listen(changes.add);

      await service.endSession();
      await pumpEventQueue();

      expect(service.session, isNull);
      expect(await const SessionStore().read(), isNull);
      expect(changes, [null]);
      await subscription.cancel();
    });

    test("turns the answer of a query sent in the session into SessionExpiredError", () async {
      final answer = Completer<http.Response>();
      api.answer("Me", (_) => answer.future);
      await service.startSession(_session(now));
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      await service.endSession();
      answer.complete(dataResponse({"me": _me()}));

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
    });

    test("turns the error of a query sent in the session into SessionExpiredError", () async {
      final answer = Completer<http.Response>();
      api.answer("Me", (_) => answer.future);
      await service.startSession(_session(now));
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      await service.endSession();
      answer.complete(errorResponse("ForbiddenError", fields: {"action": "read"}));

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
    });

    test("turns the answer of a mutation sent in the session into SessionExpiredError", () async {
      final answer = Completer<http.Response>();
      api.answer("SignOut", (_) => answer.future);
      await service.startSession(_session(now));
      final mutation = service.performMutation(_signOutMutation);
      await pumpEventQueue();

      await service.endSession();
      answer.complete(dataResponse({"signOut": null}));

      await expectLater(mutation, throwsA(isA<SessionExpiredError>()));
    });

    test("drops the answer also when the next session has started meanwhile", () async {
      final answer = Completer<http.Response>();
      api.answer("Me", (_) => answer.future);
      await service.startSession(_session(now, accessToken: "access-a"));
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      await service.endSession();
      await service.startSession(_session(now, accessToken: "access-b"));
      answer.complete(dataResponse({"me": _me()}));

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
    });

    test("returns the answer of a request sent without a session", () async {
      final answer = Completer<http.Response>();
      api.answer("Me", (_) => answer.future);
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      await service.startSession(_session(now));
      await service.endSession();
      answer.complete(dataResponse({"me": _me()}));

      expect((await query).data!["me"]["id"], "u-1");
    });

    test("starts no session from a refresh that answers after its session ended", () async {
      final refresh = Completer<http.Response>();
      api.answer("RefreshSession", (_) => refresh.future);
      api.answer("Me", (_) => dataResponse({"me": _me()}));
      await service.startSession(_session(now, accessToken: "access-a", refreshToken: "refresh-a", accessTokenValidFor: const Duration(seconds: 10)));
      final changes = <Session?>[];
      final subscription = service.sessionChanges.listen(changes.add);
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      await service.endSession();
      refresh.complete(dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-a2", refreshToken: "refresh-a2")}));

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
      await pumpEventQueue();
      expect(service.session, isNull);
      expect(await const SessionStore().read(), isNull);
      expect(changes, [null]);
      expect(api.operations, ["RefreshSession"]);
      await subscription.cancel();
    });

    test("leaves nothing stored when a refresh is still storing the session it ends", () async {
      final store = _SlowWritingStore();
      final slow = GraphqlService(sessionStore: store, httpClient: MockClient(api.handle), now: () => now);
      addTearDown(slow.close);
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-a2", refreshToken: "refresh-a2")}));
      await slow.startSession(_session(now, accessToken: "access-a", refreshToken: "refresh-a", accessTokenValidFor: Duration.zero));
      final changes = <Session?>[];
      final subscription = slow.sessionChanges.listen(changes.add);
      final held = store.held = Completer<void>();
      final dropped = expectLater(slow.performQuery(_meQuery), throwsA(isA<SessionExpiredError>()));
      await pumpEventQueue();

      final ended = slow.endSession();
      await pumpEventQueue();
      held.complete();
      await ended;
      await dropped;

      expect(slow.session, isNull);
      expect(await store.read(), isNull);
      expect(changes, [null]);
      expect(api.operations, ["RefreshSession"]);
      await subscription.cancel();
    });

    test("keeps the next session stored, and sends nothing in it, when a refresh was still storing the ended one", () async {
      final store = _SlowWritingStore();
      final slow = GraphqlService(sessionStore: store, httpClient: MockClient(api.handle), now: () => now);
      addTearDown(slow.close);
      api.answer("RefreshSession", (_) => dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-a2", refreshToken: "refresh-a2")}));
      await slow.startSession(_session(now, accessToken: "access-a", refreshToken: "refresh-a", accessTokenValidFor: Duration.zero));
      final held = store.held = Completer<void>();
      final dropped = expectLater(slow.performMutation(_signOutMutation), throwsA(isA<SessionExpiredError>()));
      await pumpEventQueue();

      final ended = slow.endSession();
      final started = slow.startSession(_session(now, accessToken: "access-b", refreshToken: "refresh-b"));
      held.complete();
      await Future.wait([ended, started, dropped]);

      expect((await store.read())!.accessToken, "access-b");
      expect(slow.session!.accessToken, "access-b");
      expect(api.operations, ["RefreshSession"]);
    });

    test("deletes the stored session also after a write failed", () async {
      final store = _SlowWritingStore();
      final failing = GraphqlService(sessionStore: store, httpClient: MockClient(api.handle), now: () => now);
      addTearDown(failing.close);
      await failing.startSession(_session(now));
      store.held = Completer<void>()..future.ignore();
      final start = expectLater(failing.startSession(_session(now, accessToken: "access-2")), throwsA(isA<PlatformException>()));
      store.held!.completeError(PlatformException(code: "write", message: "The storage is full."));
      await start;

      await failing.endSession();

      expect(await store.read(), isNull);
    });

    test("keeps the next session when a refresh of the ended one answers", () async {
      final refresh = Completer<http.Response>();
      api.answer("RefreshSession", (_) => refresh.future);
      await service.startSession(_session(now, accessToken: "access-a", accessTokenValidFor: const Duration(seconds: 10)));
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      await service.endSession();
      await service.startSession(_session(now, accessToken: "access-b", refreshToken: "refresh-b"));
      refresh.complete(dataResponse({"refreshSession": _sessionPayload(now, accessToken: "access-a2")}));

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
      expect(service.session!.accessToken, "access-b");
      expect((await const SessionStore().read())!.accessToken, "access-b");
    });

    test("keeps the next session when a refresh of the ended one is refused", () async {
      final refresh = Completer<http.Response>();
      api.answer("RefreshSession", (_) => refresh.future);
      await service.startSession(_session(now, accessToken: "access-a", accessTokenValidFor: const Duration(seconds: 10)));
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      await service.endSession();
      await service.startSession(_session(now, accessToken: "access-b", refreshToken: "refresh-b"));
      final changes = <Session?>[];
      final subscription = service.sessionChanges.listen(changes.add);
      refresh.complete(errorResponse("InvalidRefreshTokenError"));

      await expectLater(query, throwsA(isA<SessionExpiredError>()));
      await pumpEventQueue();
      expect(service.session!.accessToken, "access-b");
      expect(changes, isEmpty);
      await subscription.cancel();
    });

    test("does not send a request again under the next session when the ended one is refused", () async {
      final answer = Completer<http.Response>();
      api.answer("SignOut", (_) => answer.future);
      await service.startSession(_session(now, accessToken: "access-a"));
      final mutation = service.performMutation(_signOutMutation);
      await pumpEventQueue();

      await service.endSession();
      await service.startSession(_session(now, accessToken: "access-b", refreshToken: "refresh-b"));
      answer.complete(errorResponse("UnauthenticatedError"));

      await expectLater(mutation, throwsA(isA<SessionExpiredError>()));
      expect(api.operations, ["SignOut"]);
      expect(api.requests.single.authorization, "Bearer access-a");
    });

    test("returns the answer of a request whose session is still on", () async {
      final answer = Completer<http.Response>();
      api.answer("Me", (_) => answer.future);
      await service.startSession(_session(now));
      final query = service.performQuery(_meQuery);
      await pumpEventQueue();

      answer.complete(dataResponse({"me": _me()}));

      expect((await query).data!["me"]["id"], "u-1");
    });
  });
}

/// Holds back what it read until [held] completes, as slow storage does.
class _HeldSessionStore extends SessionStore {
  Completer<void>? held;

  @override
  Future<Session?> read() async {
    final stored = await super.read();
    await held?.future;
    return stored;
  }
}

class _UnwritableSessionStore extends SessionStore {
  const _UnwritableSessionStore();

  @override
  Future<void> write(Session session) => throw PlatformException(code: "write", message: "The keychain is locked.");
}

class _UnreadableSessionStore extends SessionStore {
  const _UnreadableSessionStore();

  @override
  Future<Session?> read() => throw PlatformException(code: "read", message: "The keychain is locked.");
}

/// Stores as the browser does, whose write works first: only once [held] completes,
/// while a delete takes effect at once.
class _SlowWritingStore extends SessionStore {
  Completer<void>? held;

  @override
  Future<void> write(Session session) async {
    await held?.future;
    await super.write(session);
  }
}

DateTime _in15Minutes(DateTime now) => now.add(const Duration(minutes: 15)).toLocal();

Map<String, dynamic> _me() => {"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": "Paula Fahrgast"};

Map<String, dynamic> _sessionPayload(DateTime now, {String accessToken = "access", String refreshToken = "refresh"}) => {
  "session": {
    "accessToken": accessToken,
    "accessTokenExpiresAt": now.add(const Duration(minutes: 15)).toIso8601String(),
    "refreshToken": refreshToken,
    "expiresAt": now.add(const Duration(days: 60)).toIso8601String(),
  },
};

Session _session(
  DateTime now, {
  String accessToken = "access",
  String refreshToken = "refresh",
  Duration accessTokenValidFor = const Duration(minutes: 15),
  Duration validFor = const Duration(days: 60),
  String? signInId,
}) => Session(
  accessToken: accessToken,
  accessTokenExpiresAt: now.add(accessTokenValidFor).toLocal(),
  refreshToken: refreshToken,
  expiresAt: now.add(validFor).toLocal(),
  signInId: signInId,
);

/// The errors [body] leaves uncaught, as the app's zone would receive them.
Future<List<Object>> _uncaughtErrorsOf(Future<void> Function() body) async {
  final uncaught = <Object>[];
  final done = Completer<void>();
  unawaited(runZonedGuarded(() => body().whenComplete(done.complete), (error, _) => uncaught.add(error)));
  await done.future;
  return uncaught;
}
