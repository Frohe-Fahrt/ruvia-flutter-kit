import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  late ViewerCubit cubit;

  setUp(() => cubit = ViewerCubit());

  tearDown(() => cubit.close());

  group("updateViewer", () {
    test("holds who signed in", () {
      cubit.updateViewer(viewer: _user());

      expect(cubit.state.viewer, _user());
    });
  });

  group("clearViewer", () {
    test("forgets who was signed in", () {
      cubit.updateViewer(viewer: _user());

      cubit.clearViewer();

      expect(cubit.state.viewer, isNull);
    });
  });
}

User _user() => const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast");
