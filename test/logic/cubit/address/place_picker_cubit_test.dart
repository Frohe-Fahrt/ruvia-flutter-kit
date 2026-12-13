import "dart:async";

import "package:bloc/bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/recording_bloc_observer.dart";

class MockAddressSearch extends Mock implements RuviaAddressSearch {}

void main() {
  const station = RuviaPlace(label: "Bahnhofstraße 1, 19288 Ludwigslust", latitude: 53.32681, longitude: 11.49987);
  const castle = RuviaPlace(label: "Schlossfreiheit 1, 19288 Ludwigslust", latitude: 53.3247, longitude: 11.4883);

  late MockAddressSearch search;
  late PlacePickerCubit cubit;

  setUp(() {
    search = MockAddressSearch();
    cubit = PlacePickerCubit(search: search);
  });

  tearDown(() => cubit.close());

  group("PlacePickerCubit", () {
    test("starts with the place it is given", () async {
      final started = PlacePickerCubit(search: search, start: castle);
      addTearDown(started.close);

      expect(started.state, const PlacePickerState(place: castle));
    });

    test("starts without a place", () {
      expect(cubit.state, const PlacePickerState());
    });
  });

  group("lookUp", () {
    test("finds the address nearest to the point, with its own coordinates", () async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);

      await cubit.lookUp(53.3268, 11.4999);

      expect(cubit.state, const PlacePickerState(place: station));
    });

    test("drops the place before while it looks up the next", () async {
      final answer = Completer<RuviaPlace>();
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) => answer.future);
      final started = PlacePickerCubit(search: search, start: castle);
      addTearDown(started.close);

      final lookUp = started.lookUp(53.3268, 11.4999);

      expect(started.state, const PlacePickerState(loadingId: "lookingUpAddress"));
      answer.complete(station);
      await lookUp;
    });

    test("keeps only the answer of the last lookup", () async {
      final first = Completer<RuviaPlace>();
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) => first.future);
      when(() => search.addressAt(53.3247, 11.4883)).thenAnswer((_) async => castle);

      final firstLookUp = cubit.lookUp(53.3268, 11.4999);
      await cubit.lookUp(53.3247, 11.4883);
      first.complete(station);
      await firstLookUp;

      expect(cubit.state, const PlacePickerState(place: castle));
    });

    test("looks up a point once when the map comes to rest on it again, as when the map only changes its size", () async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);

      await cubit.lookUp(53.3268, 11.4999);
      await cubit.lookUp(53.3268, 11.4999);

      expect(cubit.state, const PlacePickerState(place: station));
      verify(() => search.addressAt(53.3268, 11.4999)).called(1);
    });

    test("keeps looking up a point once while its answer is still on the way", () async {
      final answer = Completer<RuviaPlace>();
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) => answer.future);

      final lookUp = cubit.lookUp(53.3268, 11.4999);
      await cubit.lookUp(53.3268, 11.4999);
      answer.complete(station);
      await lookUp;

      expect(cubit.state, const PlacePickerState(place: station));
      verify(() => search.addressAt(53.3268, 11.4999)).called(1);
    });

    test("keeps what it said about a point when the map comes to rest on it again", () async {
      when(() => search.addressAt(54.5, 11.0)).thenThrow(const OutsideAreaError("Hier ist keine Adresse in der Nähe."));

      await cubit.lookUp(54.5, 11.0);
      await cubit.lookUp(54.5, 11.0);

      expect(cubit.state, const PlacePickerState(errorType: AddressSearchErrorType.outsideArea));
      verify(() => search.addressAt(54.5, 11.0)).called(1);
    });

    test("looks up a point again once the map has been at another point", () async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);
      when(() => search.addressAt(53.3247, 11.4883)).thenAnswer((_) async => castle);

      await cubit.lookUp(53.3268, 11.4999);
      await cubit.lookUp(53.3247, 11.4883);
      await cubit.lookUp(53.3268, 11.4999);

      expect(cubit.state, const PlacePickerState(place: station));
      verify(() => search.addressAt(53.3268, 11.4999)).called(2);
    });

    test("says there is no address near when the point lies outside every area", () async {
      when(() => search.addressAt(54.5, 11.0)).thenThrow(const OutsideAreaError("Hier ist keine Adresse in der Nähe."));

      await cubit.lookUp(54.5, 11.0);

      expect(cubit.state, const PlacePickerState(errorType: AddressSearchErrorType.outsideArea));
    });

    test("says there is no connection when the lookup got no answer", () async {
      when(() => search.addressAt(53.3268, 11.4999)).thenThrow(const NetworkError("offline"));

      await cubit.lookUp(53.3268, 11.4999);

      expect(cubit.state, const PlacePickerState(errorType: AddressSearchErrorType.noConnection));
    });

    test("reports an unexpected error and stops looking up", () async {
      final observer = RecordingBlocObserver();
      final previous = Bloc.observer;
      Bloc.observer = observer;
      addTearDown(() => Bloc.observer = previous);
      when(() => search.addressAt(53.3268, 11.4999)).thenThrow(StateError("boom"));

      await cubit.lookUp(53.3268, 11.4999);

      expect(cubit.state, const PlacePickerState());
      expect(observer.errors.single, isA<StateError>());
    });

    test("emits nothing and reports nothing once closed before the answer", () async {
      final observer = RecordingBlocObserver();
      final previous = Bloc.observer;
      Bloc.observer = observer;
      addTearDown(() => Bloc.observer = previous);
      final answer = Completer<RuviaPlace>();
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) => answer.future);

      final lookUp = cubit.lookUp(53.3268, 11.4999);
      await cubit.close();
      answer.complete(station);
      await lookUp;

      expect(cubit.state, const PlacePickerState(loadingId: "lookingUpAddress"));
      expect(observer.errors, isEmpty);
    });
  });

  group("showFromAfar", () {
    test("asks to zoom in and drops the place", () {
      final started = PlacePickerCubit(search: search, start: castle);
      addTearDown(started.close);

      started.showFromAfar();

      expect(started.state, const PlacePickerState(needsZoom: true));
    });

    test("looks up the point before again once the map comes close enough", () async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);

      await cubit.lookUp(53.3268, 11.4999);
      cubit.showFromAfar();
      await cubit.lookUp(53.3268, 11.4999);

      expect(cubit.state, const PlacePickerState(place: station));
      verify(() => search.addressAt(53.3268, 11.4999)).called(2);
    });

    test("drops the answer of a lookup still on its way", () async {
      final answer = Completer<RuviaPlace>();
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) => answer.future);

      final lookUp = cubit.lookUp(53.3268, 11.4999);
      cubit.showFromAfar();
      answer.complete(station);
      await lookUp;

      expect(cubit.state, const PlacePickerState(needsZoom: true));
    });
  });
}
