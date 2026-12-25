import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:url_launcher/url_launcher.dart";

void main() {
  group("dialUri", () {
    test("dials the digits of a number as people write it", () {
      expect(RuviaPhoneService.dialUri("030 23125 000"), Uri.parse("tel:03023125000"));
      expect(RuviaPhoneService.dialUri("(0171) 123-45/67"), Uri.parse("tel:01711234567"));
    });

    test("keeps the plus of an international number", () {
      expect(RuviaPhoneService.dialUri(" +49 171 1234567 "), Uri.parse("tel:+491711234567"));
    });
  });

  group("call", () {
    late List<Uri> opened;

    setUp(() {
      opened = [];
      addTearDown(() => RuviaPhoneService.debugOpenLink = launchUrl);
    });

    test("asks the device to dial the number", () async {
      RuviaPhoneService.debugOpenLink = (url) async {
        opened.add(url);
        return true;
      };

      expect(await const RuviaPhoneService().call("030 23125 000"), isTrue);
      expect(opened, [Uri.parse("tel:03023125000")]);
    });

    test("is false when the device dials nothing", () async {
      RuviaPhoneService.debugOpenLink = (url) async => false;

      expect(await const RuviaPhoneService().call("030 23125 000"), isFalse);
    });

    test("is false when the device cannot make calls", () async {
      RuviaPhoneService.debugOpenLink = (url) => throw StateError("no phone");

      expect(await const RuviaPhoneService().call("030 23125 000"), isFalse);
    });
  });
}
