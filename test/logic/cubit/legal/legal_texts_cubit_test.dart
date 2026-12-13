import "dart:async";

import "package:bloc/bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/recording_bloc_observer.dart";

class MockLegalTextRepo extends Mock implements LegalTextRepo {}

void main() {
  late MockLegalTextRepo legalTextRepo;
  late LegalTextsCubit cubit;

  setUp(() {
    legalTextRepo = MockLegalTextRepo();
    cubit = LegalTextsCubit(legalTextRepo: legalTextRepo);
  });

  tearDown(() => cubit.close());

  LegalText imprint({int version = 1}) => LegalText(
    id: "t-$version",
    kind: LegalTextKind.imprint,
    version: version,
    url: "https://www.vlp-mobil.de/impressum",
    publishedAt: DateTime(2026, 12, 13),
  );

  group("init", () {
    test("loads the current texts", () async {
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint()]);

      await cubit.init();

      expect(cubit.state, LegalTextsState(legalTexts: [imprint()], loaded: true));
    });

    test("loads once, also when called while loading", () async {
      final answer = Completer<List<LegalText>>();
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) => answer.future);

      final first = cubit.init();
      expect(cubit.state.loadingId, "legalTexts");
      await cubit.init();
      answer.complete([imprint()]);
      await first;
      await cubit.init();

      verify(() => legalTextRepo.legalTexts()).called(1);
    });

    test("an installation without texts is loaded with none", () async {
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => []);

      await cubit.init();

      expect(cubit.state, const LegalTextsState(loaded: true));
    });

    test("forwards an error, stops loading and tries again next time", () async {
      final observer = RecordingBlocObserver();
      final previous = Bloc.observer;
      Bloc.observer = observer;
      addTearDown(() => Bloc.observer = previous);
      when(() => legalTextRepo.legalTexts()).thenThrow(const NetworkError("offline"));

      await cubit.init();

      expect(cubit.state, const LegalTextsState());
      expect(observer.errors, [isA<NetworkError>()]);

      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint()]);
      await cubit.init();
      expect(cubit.state.legalTexts, [imprint()]);
    });
  });

  group("refresh", () {
    test("loads again, also when loaded", () async {
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint()]);
      await cubit.init();
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint(version: 2)]);

      await cubit.refresh();

      expect(cubit.state.legalTexts, [imprint(version: 2)]);
    });
  });

  group("textOf", () {
    test("finds the text of a kind, or none while it is not published", () {
      final state = LegalTextsState(legalTexts: [imprint()], loaded: true);

      expect(state.textOf(LegalTextKind.imprint), imprint());
      expect(state.textOf(LegalTextKind.privacyNotice), isNull);
    });
  });
}
