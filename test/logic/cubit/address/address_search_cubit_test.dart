import "dart:async";

import "package:bloc/bloc.dart";
import "package:fake_async/fake_async.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/recording_bloc_observer.dart";

class MockAddressSearch extends Mock implements RuviaAddressSearch {}

void main() {
  const station = RuviaPlace(label: "Bahnhofstraße 1, 19288 Ludwigslust", latitude: 53.3268, longitude: 11.4999);
  const castle = RuviaPlace(label: "Schlossfreiheit 1, 19288 Ludwigslust", latitude: 53.3247, longitude: 11.4883);

  late MockAddressSearch search;
  late AddressSearchCubit cubit;

  setUp(() {
    search = MockAddressSearch();
    cubit = AddressSearchCubit(search: search);
  });

  tearDown(() => cubit.close());

  group("searchFor", () {
    test("asks once typing has paused, with the trimmed text, and keeps the places found", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions("Bahnhofstr")).thenAnswer((_) async => [station]);

        cubit.searchFor(" Bahnhofstr ");

        expect(cubit.state, const AddressSearchState(loadingId: "searchingAddresses", text: "Bahnhofstr"));
        async.elapse(const Duration(milliseconds: 299));
        verifyNever(() => search.addressSuggestions(any()));
        async.elapse(const Duration(milliseconds: 1));
        async.flushMicrotasks();

        verify(() => search.addressSuggestions("Bahnhofstr")).called(1);
        expect(cubit.state, const AddressSearchState(text: "Bahnhofstr", suggestions: [station]));
      });
    });

    test("asks only for the text typed last while typing goes on", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions(any())).thenAnswer((_) async => [station]);

        cubit.searchFor("Bah");
        async.elapse(const Duration(milliseconds: 200));
        cubit.searchFor("Bahn");
        async.elapse(const Duration(milliseconds: 200));
        cubit.searchFor("Bahnh");
        async.elapse(const Duration(milliseconds: 300));
        async.flushMicrotasks();

        verify(() => search.addressSuggestions("Bahnh")).called(1);
        verifyNoMoreInteractions(search);
      });
    });

    test("keeps the places found before while the next text is looked up", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station]);
        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        cubit.searchFor("Bahnhofs");

        expect(cubit.state, const AddressSearchState(loadingId: "searchingAddresses", text: "Bahnhofs", suggestions: [station]));
      });
    });

    test("asks nothing for text under three characters, and drops the places found", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station]);
        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        cubit.searchFor(" Ba ");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        expect(cubit.state, const AddressSearchState(text: "Ba"));
        verify(() => search.addressSuggestions("Bahnhof")).called(1);
        verifyNoMoreInteractions(search);
      });
    });

    test("drops an answer for a text that was changed meanwhile", () {
      fakeAsync((async) {
        final first = Completer<List<RuviaPlace>>();
        when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) => first.future);
        when(() => search.addressSuggestions("Schloss")).thenAnswer((_) async => [castle]);
        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);

        cubit.searchFor("Schloss");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();
        first.complete([station]);
        async.flushMicrotasks();

        expect(cubit.state, const AddressSearchState(text: "Schloss", suggestions: [castle]));
      });
    });

    test("drops an answer that comes after the field was left", () {
      fakeAsync((async) {
        final answer = Completer<List<RuviaPlace>>();
        when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) => answer.future);
        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);

        cubit.clear();
        answer.complete([station]);
        async.flushMicrotasks();

        expect(cubit.state, const AddressSearchState());
      });
    });

    test("says there is no connection when the lookup got no answer", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions("Bahnhof")).thenThrow(const NetworkError("offline"));

        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        expect(cubit.state, const AddressSearchState(text: "Bahnhof", errorType: AddressSearchErrorType.noConnection));
      });
    });

    test("says the address search is unavailable when the service behind the API did not answer", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions("Bahnhof")).thenThrow(const ServiceUnavailableError("geocoding"));

        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        expect(cubit.state.errorType, AddressSearchErrorType.unavailable);
        expect(cubit.state.loadingId, "");
      });
    });

    test("forgets the failure once the next text is typed", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions("Bahnhof")).thenThrow(const NetworkError("offline"));
        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        cubit.searchFor("Bahnhofs");

        expect(cubit.state.errorType, isNull);
      });
    });

    test("reports an unexpected error and stops searching", () {
      fakeAsync((async) {
        final observer = RecordingBlocObserver();
        final previous = Bloc.observer;
        Bloc.observer = observer;
        addTearDown(() => Bloc.observer = previous);
        when(() => search.addressSuggestions("Bahnhof")).thenThrow(StateError("boom"));

        cubit.searchFor("Bahnhof");
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        expect(cubit.state.loadingId, "");
        expect(observer.errors.single, isA<StateError>());
      });
    });
  });

  group("clear", () {
    test("drops the places found and asks nothing for the text typed last", () {
      fakeAsync((async) {
        when(() => search.addressSuggestions(any())).thenAnswer((_) async => [station]);
        cubit.searchFor("Bahnhof");

        cubit.clear();
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        expect(cubit.state, const AddressSearchState());
        verifyNever(() => search.addressSuggestions(any()));
      });
    });
  });

  group("close", () {
    test("asks nothing once closed", () {
      fakeAsync((async) {
        // A cubit of its own: one closed in the fake zone is never closed again outside it.
        final closing = AddressSearchCubit(search: search);
        when(() => search.addressSuggestions(any())).thenAnswer((_) async => [station]);
        closing.searchFor("Bahnhof");

        closing.close();
        async.elapse(AddressSearchCubit.typingPause);
        async.flushMicrotasks();

        verifyNever(() => search.addressSuggestions(any()));
      });
    });
  });
}
